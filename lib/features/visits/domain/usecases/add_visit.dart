import 'package:uuid/uuid.dart';

import '../../../../core/clock.dart';
import '../../../../core/error/failures.dart';
import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

/// Makes one new visit and saves it on the phone. It does not wait for sync.
class AddVisit {
  AddVisit({
    required VisitRepository repository,
    required Clock clock,
    String Function()? newId,
  }) : _repository = repository,
       _clock = clock,
       _newId = newId ?? (() => const Uuid().v4());

  final VisitRepository _repository;
  final Clock _clock;
  final String Function() _newId;

  Future<void> call({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) async {
    final visit = Visit(
      id: _newId(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: _clock.now(),
      syncStatus: SyncStatus.pending,
    );
    try {
      await _repository.save(visit);
    } on Failure {
      rethrow;
    } catch (_) {
      throw const Failure('Could not save the visit on this phone. Try again.');
    }
  }
}
