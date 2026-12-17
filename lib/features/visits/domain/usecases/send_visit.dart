import '../entities/visit.dart';
import '../repositories/visit_repository.dart';
import '../visit_api.dart';

/// Sends one visit to the API and saves its new status on the phone.
///
/// It marks the visit syncing, calls [VisitApi.send], then marks it synced or
/// failed. The visit id makes a retry safe.
class SendVisit {
  SendVisit({required VisitRepository repository, required VisitApi api})
    : _repository = repository,
      _api = api;

  final VisitRepository _repository;
  final VisitApi _api;

  /// [onChanged] runs after each status change, so the UI can reload.
  Future<void> call(Visit visit, {void Function()? onChanged}) async {
    final syncing = visit.copyWith(
      syncStatus: SyncStatus.syncing,
      attemptCount: visit.attemptCount + 1,
    );
    await _repository.save(syncing);
    onChanged?.call();

    try {
      await _api.send(syncing);
      await _repository.save(
        syncing.copyWith(syncStatus: SyncStatus.synced, clearLastError: true),
      );
    } catch (error) {
      await _repository.save(
        syncing.copyWith(
          syncStatus: SyncStatus.failed,
          lastError: error is ApiException ? error.message : error.toString(),
        ),
      );
    }
    onChanged?.call();
  }
}
