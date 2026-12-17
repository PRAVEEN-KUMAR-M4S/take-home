import 'package:uuid/uuid.dart';

import '../../../../core/clock.dart';
import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

/// Makes one new visit and saves it on the phone. It does not wait for sync.
class AddVisit {
  AddVisit({required VisitRepository repository, required Clock clock})
    : _repository = repository,
      _clock = clock;

  final VisitRepository _repository;
  final Clock _clock;

  Future<void> call({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) async {
    final visit = Visit(
      id: const Uuid().v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: _clock.now(),
      syncStatus: SyncStatus.pending,
    );
    await _repository.save(visit);
  }
}
