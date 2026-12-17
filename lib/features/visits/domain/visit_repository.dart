import 'sync_status.dart';
import 'visit.dart';

/// Local storage for visits. The rest of the app never touches Hive directly.
abstract interface class VisitRepository {
  /// All stored visits, oldest first.
  Future<List<Visit>> getAll();

  /// Inserts a new visit, or replaces the stored visit with the same id.
  Future<void> save(Visit visit);

  /// Resets visits left in [SyncStatus.syncing] to [SyncStatus.pending].
  ///
  /// Call this on app start: the app may have been killed mid-request.
  Future<void> resetSyncingToPending();
}
