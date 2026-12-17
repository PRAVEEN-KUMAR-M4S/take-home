import '../repositories/visit_repository.dart';

/// Resets visits left in "syncing" to "pending". Call this on app start:
/// the app may have been killed mid-request.
class ResetSyncingVisits {
  ResetSyncingVisits({required VisitRepository repository})
    : _repository = repository;

  final VisitRepository _repository;

  Future<void> call() => _repository.resetSyncingToPending();
}
