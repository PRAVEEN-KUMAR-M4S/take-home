import 'package:hive_ce/hive.dart';

import '../domain/sync_status.dart';
import '../domain/visit.dart';

/// Stores visits as plain maps in one Hive box. The key is the visit id.
///
/// The map format stays in this data layer, so [Visit] does not know how it
/// is stored.
class HiveVisitDataSource {
  HiveVisitDataSource(this._box);

  final Box<dynamic> _box;

  /// All stored visits, oldest first.
  Future<List<Visit>> readAll() async {
    final visits = _box.values
        .whereType<Map>()
        .map((raw) => _fromMap(Map<String, dynamic>.from(raw)))
        .toList();
    visits.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return visits;
  }

  Future<void> put(Visit visit) => _box.put(visit.id, _toMap(visit));

  /// Plain map for Hive storage. No code generation is needed.
  static Map<String, dynamic> _toMap(Visit visit) => {
    'id': visit.id,
    'shopName': visit.shopName,
    'outcome': visit.outcome.name,
    'note': visit.note,
    'createdAt': visit.createdAt.toIso8601String(),
    'syncStatus': visit.syncStatus.name,
    'attemptCount': visit.attemptCount,
    'lastError': visit.lastError,
  };

  static Visit _fromMap(Map<String, dynamic> map) => Visit(
    id: map['id'] as String,
    shopName: map['shopName'] as String,
    outcome: VisitOutcome.values.byName(map['outcome'] as String),
    note: map['note'] as String? ?? '',
    createdAt: DateTime.parse(map['createdAt'] as String),
    syncStatus:
        SyncStatus.values.asNameMap()[map['syncStatus']] ?? SyncStatus.pending,
    attemptCount: map['attemptCount'] as int? ?? 0,
    lastError: map['lastError'] as String?,
  );
}
