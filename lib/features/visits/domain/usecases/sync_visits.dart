import 'dart:async';
import 'dart:math';

import '../../../../core/clock.dart';
import '../entities/visit.dart';
import '../repositories/visit_repository.dart';
import '../visit_api.dart';

/// Retry backoff: 2s, 4s, 8s, ... capped at 60s.
const Duration defaultInitialRetryDelay = Duration(seconds: 2);
const Duration defaultMaxRetryDelay = Duration(seconds: 60);

/// Pushes unsynced visits to the API, one visit at a time.
///
/// Pure Dart: it has no Flutter imports. The UI calls [triggerSync] from its
/// triggers and reloads visits when [changes] fires.
class SyncVisits {
  SyncVisits({
    required VisitRepository repository,
    required VisitApi api,
    required TimerFactory timers,
    Duration initialRetryDelay = defaultInitialRetryDelay,
    Duration maxRetryDelay = defaultMaxRetryDelay,
  }) : _repository = repository,
       _api = api,
       _timers = timers,
       _initialRetryDelay = initialRetryDelay,
       _maxRetryDelay = maxRetryDelay;

  final VisitRepository _repository;
  final VisitApi _api;
  final TimerFactory _timers;
  final Duration _initialRetryDelay;
  final Duration _maxRetryDelay;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires when a visit changes sync state. The UI reloads on each event.
  Stream<void> get changes => _changes.stream;

  bool _running = false;
  bool _runAgain = false;
  bool _recovered = false;
  bool _disposed = false;
  CancelToken? _retryTimer;

  /// Starts a sync pass, or asks for one more pass right after the current one.
  ///
  /// Safe to call at any time and from any trigger. Only one pass runs at a
  /// time. A trigger during a pass makes the pass run once more when it ends,
  /// so a visit saved during a pass is not missed.
  Future<void> triggerSync() async {
    if (_disposed) return;
    if (_running) {
      _runAgain = true;
      return;
    }

    _running = true;
    try {
      do {
        _runAgain = false;
        _cancelRetryTimer();
        await _runPass();
      } while (_runAgain && !_disposed);
    } finally {
      _running = false;
    }
  }

  Future<void> _runPass() async {
    // App start: a visit left in "syncing" may have been killed mid-request.
    if (!_recovered) {
      try {
        await _repository.resetSyncingToPending();
        _recovered = true;
      } catch (_) {
        return; // Try again on the next pass.
      }
    }

    final List<Visit> visits;
    try {
      visits = await _repository.getAll();
    } catch (_) {
      return;
    }

    // getAll returns oldest first. Synced visits need no work.
    for (final visit in visits) {
      if (visit.syncStatus == SyncStatus.synced) continue;
      if (_disposed) return;
      try {
        await _syncOne(visit);
      } catch (_) {
        // One visit must not block the others. It stays unsynced and is
        // picked up again by the next pass.
      }
    }

    await _scheduleRetryIfNeeded();
  }

  Future<void> _syncOne(Visit visit) async {
    final attempt = visit.copyWith(
      syncStatus: SyncStatus.syncing,
      attemptCount: visit.attemptCount + 1,
    );
    await _repository.save(attempt);
    _notify();

    try {
      await _api.send(attempt);
      await _repository.save(
        attempt.copyWith(syncStatus: SyncStatus.synced, clearLastError: true),
      );
    } catch (error) {
      await _repository.save(
        attempt.copyWith(
          syncStatus: SyncStatus.failed,
          lastError: error is ApiException ? error.message : error.toString(),
        ),
      );
    }
    _notify();
  }

  Future<void> _scheduleRetryIfNeeded() async {
    if (_disposed) return;

    final List<Visit> visits;
    try {
      visits = await _repository.getAll();
    } catch (_) {
      return;
    }

    final unsynced = visits.where(
      (visit) => visit.syncStatus != SyncStatus.synced,
    );
    if (unsynced.isEmpty || _disposed) return;

    // The visit with the fewest attempts decides when the next pass runs.
    final attempts = unsynced.map((visit) => visit.attemptCount).reduce(min);
    // The pass that starts next cancels this timer, also when this timer fired.
    _retryTimer = _timers.create(_retryDelay(attempts), triggerSync);
  }

  /// Delay after the [attemptCount]-th failed attempt:
  /// 2s, 4s, 8s, 16s, 32s, 60s, 60s, ...
  Duration _retryDelay(int attemptCount) {
    final exponent = (attemptCount - 1).clamp(0, 30);
    final delayMs = min(
      _initialRetryDelay.inMilliseconds * pow(2, exponent),
      _maxRetryDelay.inMilliseconds,
    );
    return Duration(milliseconds: delayMs.round());
  }

  void _cancelRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> dispose() async {
    _disposed = true;
    _cancelRetryTimer();
    await _changes.close();
  }
}
