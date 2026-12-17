import '../domain/sync_status.dart';
import '../domain/visit.dart';
import '../domain/visit_repository.dart';
import 'hive_visit_data_source.dart';

class HiveVisitRepository implements VisitRepository {
  HiveVisitRepository(this._dataSource);

  final HiveVisitDataSource _dataSource;

  @override
  Future<List<Visit>> getAll() => _dataSource.readAll();

  @override
  Future<void> save(Visit visit) => _dataSource.put(visit);

  @override
  Future<void> resetSyncingToPending() async {
    final visits = await _dataSource.readAll();
    for (final visit in visits) {
      if (visit.syncStatus == SyncStatus.syncing) {
        await _dataSource.put(visit.copyWith(syncStatus: SyncStatus.pending));
      }
    }
  }
}
