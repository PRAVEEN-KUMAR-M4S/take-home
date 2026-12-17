import '../../domain/entities/visit.dart';

/// Converts a [Visit] to and from the plain map used by local storage.
///
/// The map format stays in the data layer, so [Visit] does not know how it
/// is stored. No code generation is needed.
class VisitModel {
  const VisitModel(this.visit);

  factory VisitModel.fromEntity(Visit visit) => VisitModel(visit);

  factory VisitModel.fromMap(Map<String, dynamic> map) => VisitModel(
    Visit(
      id: map['id'] as String,
      shopName: map['shopName'] as String,
      outcome: VisitOutcome.values.byName(map['outcome'] as String),
      note: map['note'] as String? ?? '',
      createdAt: DateTime.parse(map['createdAt'] as String),
      syncStatus:
          SyncStatus.values.asNameMap()[map['syncStatus']] ??
          SyncStatus.pending,
      attemptCount: map['attemptCount'] as int? ?? 0,
      lastError: map['lastError'] as String?,
    ),
  );

  final Visit visit;

  String get id => visit.id;

  Visit toEntity() => visit;

  Map<String, dynamic> toMap() => {
    'id': visit.id,
    'shopName': visit.shopName,
    'outcome': visit.outcome.name,
    'note': visit.note,
    'createdAt': visit.createdAt.toIso8601String(),
    'syncStatus': visit.syncStatus.name,
    'attemptCount': visit.attemptCount,
    'lastError': visit.lastError,
  };
}
