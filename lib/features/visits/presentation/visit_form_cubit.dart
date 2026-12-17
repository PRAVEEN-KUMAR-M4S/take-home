import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/clock.dart';
import '../domain/sync_status.dart';
import '../domain/visit.dart';
import '../domain/visit_repository.dart';
import '../sync/sync_service.dart';
import 'visit_form_state.dart';

class VisitFormCubit extends Cubit<VisitFormState> {
  VisitFormCubit({
    required VisitRepository repository,
    required SyncService syncService,
    required Clock clock,
    String Function()? newId,
  }) : _repository = repository,
       _syncService = syncService,
       _clock = clock,
       _newId = newId ?? (() => const Uuid().v4()),
       super(const VisitFormState());

  final VisitRepository _repository;
  final SyncService _syncService;
  final Clock _clock;
  final String Function() _newId;

  bool get _locked =>
      state.status == VisitFormStatus.saving ||
      state.status == VisitFormStatus.saved;

  void shopNameChanged(String value) {
    if (_locked) return;
    emit(state.copyWith(shopName: value));
  }

  void outcomeChanged(VisitOutcome value) {
    if (_locked) return;
    emit(state.copyWith(outcome: value));
  }

  void noteChanged(String value) {
    if (_locked) return;
    emit(state.copyWith(note: value));
  }

  /// Saves the visit on the phone first, then asks for a sync in the background.
  ///
  /// A second tap while saving returns at once, so one form makes one visit.
  Future<void> save() async {
    if (_locked) return;
    if (!state.isValid) {
      emit(state.copyWith(showValidationErrors: true));
      return;
    }

    emit(state.copyWith(status: VisitFormStatus.saving, clearError: true));
    final visit = Visit(
      id: _newId(),
      shopName: state.shopName.trim(),
      outcome: state.outcome!,
      note: state.note.trim(),
      createdAt: _clock.now(),
      syncStatus: SyncStatus.pending,
    );

    try {
      await _repository.save(visit);
    } catch (_) {
      emit(
        state.copyWith(
          status: VisitFormStatus.error,
          errorMessage: 'Could not save the visit on this phone. Try again.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: VisitFormStatus.saved));
    // Saving never waits for the network. The today screen reloads through
    // SyncService.changes.
    unawaited(_syncService.triggerSync());
  }
}
