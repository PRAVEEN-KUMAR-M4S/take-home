import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/offline_simulator.dart';
import '../../domain/entities/visit.dart';
import '../../domain/repositories/visit_repository.dart';
import '../../domain/usecases/add_visit.dart';
import '../../domain/usecases/sync_visits.dart';
import 'visits_state.dart';

/// Owns today's list and the visit form. It uses domain interfaces and use
/// cases only.
class VisitsCubit extends Cubit<VisitsState> {
  VisitsCubit({
    required VisitRepository repository,
    required AddVisit addVisit,
    required SyncVisits syncVisits,
    required Clock clock,
    required OfflineSimulator offlineSimulator,
  }) : _repository = repository,
       _addVisit = addVisit,
       _syncVisits = syncVisits,
       _clock = clock,
       _offlineSimulator = offlineSimulator,
       super(VisitsState(simulateOffline: offlineSimulator.isOffline)) {
    _changesSubscription = _syncVisits.changes.listen((_) => refresh());
    refresh();
  }

  final VisitRepository _repository;
  final AddVisit _addVisit;
  final SyncVisits _syncVisits;
  final Clock _clock;
  final OfflineSimulator _offlineSimulator;
  late final StreamSubscription<void> _changesSubscription;

  bool get _formLocked =>
      state.formStatus == VisitFormStatus.saving ||
      state.formStatus == VisitFormStatus.saved;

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
    } catch (error) {
      emit(
        state.copyWith(
          status: VisitsStatus.failure,
          errorMessage: error is Failure
              ? error.message
              : 'Could not load visits from this phone.',
        ),
      );
    }
  }

  /// Manual retry. Runs a sync pass now, which retries every unsynced visit.
  Future<void> syncNow() => _syncVisits.triggerSync();

  /// Debug switch: while on, the fake API fails every call.
  Future<void> setSimulateOffline(bool offline) async {
    _offlineSimulator.isOffline = offline;
    emit(state.copyWith(simulateOffline: offline));
    if (!offline) {
      await _syncVisits.triggerSync();
    }
  }

  /// Clears the form before the visit form screen opens.
  void startNewVisit() {
    emit(state.resetForm());
  }

  void shopNameChanged(String value) {
    if (_formLocked) return;
    emit(state.copyWith(shopName: value));
  }

  void outcomeChanged(VisitOutcome value) {
    if (_formLocked) return;
    emit(state.copyWith(outcome: value));
  }

  void noteChanged(String value) {
    if (_formLocked) return;
    emit(state.copyWith(note: value));
  }

  /// Saves the visit on the phone first, then asks for a sync in the background.
  ///
  /// A second tap while saving returns at once, so one form makes one visit.
  Future<void> saveVisit() async {
    if (_formLocked) return;
    if (!state.isFormValid) {
      emit(state.copyWith(showValidationErrors: true));
      return;
    }

    emit(
      state.copyWith(formStatus: VisitFormStatus.saving, clearFormError: true),
    );

    try {
      await _addVisit(
        shopName: state.shopName,
        outcome: state.outcome!,
        note: state.note,
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          formStatus: VisitFormStatus.error,
          formErrorMessage: failure.message,
        ),
      );
      return;
    } catch (_) {
      emit(
        state.copyWith(
          formStatus: VisitFormStatus.error,
          formErrorMessage:
              'Could not save the visit on this phone. Try again.',
        ),
      );
      return;
    }

    emit(state.copyWith(formStatus: VisitFormStatus.saved));
    // Saving never waits for the network. The today screen reloads through
    // SyncVisits.changes.
    unawaited(_syncVisits.triggerSync());
  }

  static DateTime _dateOnly(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  @override
  Future<void> close() async {
    await _changesSubscription.cancel();
    return super.close();
  }
}
