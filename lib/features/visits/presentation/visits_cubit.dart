import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../core/offline_simulator.dart';
import '../domain/sync_status.dart';
import '../domain/visit_repository.dart';
import '../sync/sync_service.dart';
import 'visits_state.dart';

class VisitsCubit extends Cubit<VisitsState> {
  VisitsCubit({
    required VisitRepository repository,
    required SyncService syncService,
    required Clock clock,
    required OfflineSimulator offlineSimulator,
  }) : _repository = repository,
       _syncService = syncService,
       _clock = clock,
       _offlineSimulator = offlineSimulator,
       super(VisitsState(simulateOffline: offlineSimulator.isOffline)) {
    _changesSubscription = _syncService.changes.listen((_) => refresh());
    refresh();
  }

  final VisitRepository _repository;
  final SyncService _syncService;
  final Clock _clock;
  final OfflineSimulator _offlineSimulator;
  late final StreamSubscription<void> _changesSubscription;

  /// Reloads visits from storage. Today's visits come newest first.
  Future<void> refresh() async {
    try {
      final visits = await _repository.getAll(); // Oldest first.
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
        state.copyWith(
          status: VisitsStatus.ready,
          todayVisits: todayVisits,
          olderUnsyncedCount: olderUnsynced,
          clearError: true,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: VisitsStatus.failure,
          errorMessage: 'Could not load visits from this phone.',
        ),
      );
    }
  }

  /// Manual retry. Runs a sync pass now, which retries every unsynced visit.
  Future<void> syncNow() => _syncService.triggerSync();

  /// Debug switch: while on, the fake API fails every call.
  Future<void> setSimulateOffline(bool offline) async {
    _offlineSimulator.isOffline = offline;
    emit(state.copyWith(simulateOffline: offline));
    if (!offline) {
      await _syncService.triggerSync();
    }
  }

  static DateTime _dateOnly(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  @override
  Future<void> close() async {
    await _changesSubscription.cancel();
    return super.close();
  }
}
