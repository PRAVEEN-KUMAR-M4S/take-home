import 'package:hive_ce/hive.dart';

import '../models/visit_model.dart';

/// Name of the Hive box that holds the visits.
const String visitsBoxName = 'visits';

/// Stores visits as plain maps in one Hive box. The key is the visit id.
///
/// It reads and writes [VisitModel] only, never domain entities.
/// This is the only class that talks to Hive.
class VisitLocalDataSource {
  VisitLocalDataSource(this._box);

  final Box<dynamic> _box;

  /// All stored visits as models, in box order.
  Future<List<VisitModel>> readAll() async {
    return _box.values
        .whereType<Map>()
        .map((raw) => VisitModel.fromMap(Map<String, dynamic>.from(raw)))
        .toList();
  }

  Future<void> put(VisitModel model) => _box.put(model.id, model.toMap());
}
