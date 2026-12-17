import '../../../../core/error/failures.dart';
import '../../domain/entities/visit.dart';
import '../../domain/repositories/visit_repository.dart';
import '../datasources/visit_local_datasource.dart';

class VisitRepositoryImpl implements VisitRepository {
  VisitRepositoryImpl(this._local);

  final VisitLocalDataSource _local;

  @override
  Future<List<Visit>> getAll() async {
    try {
      return await _local.readAll();
    } catch (_) {
      throw const Failure('Could not load visits from this phone.');
    }
  }

  @override
  Future<void> save(Visit visit) async {
    try {
      await _local.put(visit);
    } catch (_) {
      throw const Failure('Could not save the visit on this phone. Try again.');
    }
  }

  @override
  Future<void> resetSyncingToPending() async {
    try {
      final visits = await _local.readAll();
      for (final visit in visits) {
        if (visit.syncStatus == SyncStatus.syncing) {
          await _local.put(visit.copyWith(syncStatus: SyncStatus.pending));
        }
      }
    } catch (_) {
      throw const Failure('Could not prepare visits for sync.');
    }
  }
}
