import 'package:hive_ce/hive.dart';

import '../../domain/entities/visit.dart';
import '../models/visit_model.dart';

/// Name of the Hive box that holds the visits.
const String visitsBoxName = 'visits';

/// Stores visits as plain maps in one Hive box. The key is the visit id.
///
/// This is the only class that talks to Hive.
class VisitLocalDataSource {
  VisitLocalDataSource(this._box);

  final Box<dynamic> _box;

  /// All stored visits, oldest first.
  Future<List<Visit>> readAll() async {
    final visits = _box.values
        .whereType<Map>()
        .map(
          (raw) =>
              VisitModel.fromMap(Map<String, dynamic>.from(raw)).toEntity(),
        )
        .toList();
    visits.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return visits;
  }

  Future<void> put(Visit visit) =>
      _box.put(visit.id, VisitModel.fromEntity(visit).toMap());
}
