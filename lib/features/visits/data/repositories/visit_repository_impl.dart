import '../../../../core/error/failures.dart';
import '../../domain/entities/visit.dart';
import '../../domain/repositories/visit_repository.dart';
import '../datasources/visit_local_datasource.dart';
import '../models/visit_model.dart';

/// Maps between the domain [Visit] and the data [VisitModel], then uses the
/// local data source. The data source never sees domain entities.
class VisitRepositoryImpl implements VisitRepository {
  VisitRepositoryImpl(this._local);

  final VisitLocalDataSource _local;

  @override
  Future<List<Visit>> getAll() async {
    try {
      final models = await _local.readAll();
      return models.map((model) => model.toEntity()).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    } catch (_) {
      throw const Failure('Could not load visits from this phone.');
    }
  }

  @override
  Future<void> save(Visit visit) async {
    try {
      await _local.put(VisitModel.fromEntity(visit));
    } catch (_) {
      throw const Failure('Could not save the visit on this phone. Try again.');
    }
  }

  @override
  Future<void> resetSyncingToPending() async {
    try {
      final models = await _local.readAll();
      for (final model in models) {
        final visit = model.toEntity();
        if (visit.syncStatus == SyncStatus.syncing) {
          await _local.put(
            VisitModel.fromEntity(
              visit.copyWith(syncStatus: SyncStatus.pending),
            ),
          );
        }
      }
    } catch (_) {
      throw const Failure('Could not prepare visits for sync.');
    }
  }
}
