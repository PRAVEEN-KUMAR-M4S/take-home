import 'dart:async';

import 'package:take_home/core/clock.dart';
import 'package:take_home/features/visits/domain/sync_status.dart';
import 'package:take_home/features/visits/domain/visit.dart';
import 'package:take_home/features/visits/domain/visit_api.dart';
import 'package:take_home/features/visits/domain/visit_repository.dart';

/// Clock that always returns the time the test sets.
class FixedClock implements Clock {
  FixedClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

class FakeTimer implements CancelToken {
  FakeTimer(this.delay, this._callback);

  final Duration delay;
  final void Function() _callback;
  bool cancelled = false;

  /// Runs the callback now, unless the timer was cancelled.
  void fire() {
    if (!cancelled) _callback();
  }

  @override
  void cancel() => cancelled = true;
}

/// Records timers instead of waiting. The test fires them by hand.
class FakeTimerFactory implements TimerFactory {
  final List<FakeTimer> created = [];

  /// Timers that were created and not cancelled.
  List<FakeTimer> get active =>
      created.where((timer) => !timer.cancelled).toList();

  @override
  CancelToken create(Duration delay, void Function() callback) {
    final timer = FakeTimer(delay, callback);
    created.add(timer);
    return timer;
  }
}

/// In-memory [VisitRepository] for tests.
class InMemoryVisitRepository implements VisitRepository {
  InMemoryVisitRepository({List<Visit> initial = const [], this.saveGate}) {
    for (final visit in initial) {
      _visits[visit.id] = visit;
    }
  }

  final Map<String, Visit> _visits = {};

  /// When set, [save] waits for this completer. A test can hold a save open.
  final Completer<void>? saveGate;

  int resetSyncingCalls = 0;

  @override
  Future<List<Visit>> getAll() async {
    final visits = _visits.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return visits;
  }

  @override
  Future<void> save(Visit visit) async {
    final gate = saveGate;
    if (gate != null) await gate.future;
    _visits[visit.id] = visit;
  }

  @override
  Future<void> resetSyncingToPending() async {
    resetSyncingCalls++;
    for (final visit in _visits.values.toList()) {
      if (visit.syncStatus == SyncStatus.syncing) {
        _visits[visit.id] = visit.copyWith(syncStatus: SyncStatus.pending);
      }
    }
  }
}

/// API whose calls wait until the test releases them.
/// Lets a test act while a sync pass is in flight.
class GatedVisitApi implements VisitApi {
  final List<String> requests = [];
  final List<Completer<void>> _gates = [];

  @override
  Future<void> send(Visit visit) {
    requests.add(visit.id);
    final gate = Completer<void>();
    _gates.add(gate);
    return gate.future;
  }

  /// Releases every call that is still waiting.
  void releaseAll() {
    for (final gate in _gates) {
      if (!gate.isCompleted) gate.complete();
    }
  }
}
