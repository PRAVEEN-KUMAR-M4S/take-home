import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

/// Returns all visits stored on the phone, oldest first.
class GetVisits {
  GetVisits({required VisitRepository repository}) : _repository = repository;

  final VisitRepository _repository;

  Future<List<Visit>> call() => _repository.getAll();
}
