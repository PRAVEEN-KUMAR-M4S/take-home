import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/offline_simulator.dart';
import '../../domain/entities/visit.dart';
import '../../domain/sync_scheduler.dart';
import '../../domain/usecases/add_visit.dart';
import '../../domain/usecases/get_visits.dart';
import 'visits_state.dart';

/// Owns today's list. It uses domain interfaces and use cases only.
class VisitsCubit extends Cubit<VisitsState> {
  VisitsCubit({
    required GetVisits getVisits,
    required AddVisit addVisit,
    required SyncScheduler syncScheduler,
    required Clock clock,
    required OfflineSimulator offlineSimulator,
  }) : _getVisits = getVisits,
       _addVisit = addVisit,
       _syncScheduler = syncScheduler,
       _clock = clock,
       _offlineSimulator = offlineSimulator,
       super(const VisitsLoading()) {
    _changesSubscription = _syncScheduler.changes.listen((_) => refresh());
    refresh();
  }

  final GetVisits _getVisits;
  final AddVisit _addVisit;
  final SyncScheduler _syncScheduler;
  final Clock _clock;
  final OfflineSimulator _offlineSimulator;
  late final StreamSubscription<void> _changesSubscription;

  /// Reloads visits from storage. Today's visits come newest first.
  Future<void> refresh() async {
    try {
      final visits = await _getVisits(); // Oldest first.
      final today = _dateOnly(_clock.now());
      final todayVisits = visits
          .where((visit) => _dateOnly(visit.createdAt) == today)
          .toList()
          .reversed
          .toList();
      final olderUnsynced = visits
          .where(
            (visit) =>
                _dateOnly(visit.createdAt) != today &&
                visit.syncStatus != SyncStatus.synced,
          )
          .length;

      emit(
        VisitsLoaded(
          todayVisits: todayVisits,
          olderUnsyncedCount: olderUnsynced,
          simulateOffline: _offlineSimulator.isOffline,
        ),
      );
    } catch (error) {
      emit(
        VisitsError(
          error is Failure
              ? error.message
              : 'Could not load visits from this phone.',
        ),
      );
    }
  }

  /// Manual retry. Runs a sync pass now, which retries every unsynced visit.
  Future<void> syncNow() => _syncScheduler.triggerSync();

  /// Debug switch: while on, the fake API fails every call.
  Future<void> setSimulateOffline(bool offline) async {
    _offlineSimulator.isOffline = offline;
    final current = state;
    if (current is VisitsLoaded) {
      emit(
        VisitsLoaded(
          todayVisits: current.todayVisits,
          olderUnsyncedCount: current.olderUnsyncedCount,
          simulateOffline: offline,
        ),
      );
    }
    if (!offline) {
      await _syncScheduler.triggerSync();
    }
  }

  /// Saves the visit on the phone first, then asks for a sync in the background.
  ///
  /// Returns false when the save fails, so the form can show an error and keep
  /// the input.
  Future<bool> saveVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) async {
    try {
      await _addVisit(shopName: shopName, outcome: outcome, note: note);
    } catch (_) {
      return false;
    }
    // Saving never waits for the network. The today screen reloads through
    // SyncScheduler.changes.
    unawaited(_syncScheduler.triggerSync());
    return true;
  }

  static DateTime _dateOnly(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  @override
  Future<void> close() async {
    await _changesSubscription.cancel();
    return super.close();
  }
}
