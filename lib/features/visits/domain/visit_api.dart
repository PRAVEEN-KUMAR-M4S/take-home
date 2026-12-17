import 'entities/visit.dart';

/// The remote endpoint that receives visits.
abstract interface class VisitApi {
  /// Sends [visit].
  ///
  /// Throws [ApiException] when the visit was not accepted. Must be
  /// idempotent by [Visit.id]: a retry must not create a duplicate.
  Future<void> send(Visit visit);
}

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
