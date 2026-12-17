import '../entities/visit.dart';
import 'get_visits.dart';
import 'send_visit.dart';

/// Sends all unsynced visits to the API, oldest first.
///
/// A failed visit stays on the phone and does not block the other visits.
class SyncVisits {
  SyncVisits({required GetVisits getVisits, required SendVisit sendVisit})
    : _getVisits = getVisits,
      _sendVisit = sendVisit;

  final GetVisits _getVisits;
  final SendVisit _sendVisit;

  /// [onChanged] runs after each status change, so the UI can reload.
  Future<void> call({void Function()? onChanged}) async {
    final List<Visit> visits;
    try {
      visits = await _getVisits(); // Oldest first.
    } catch (_) {
      return;
    }

    for (final visit in visits) {
      if (visit.syncStatus == SyncStatus.synced) continue;
      try {
        await _sendVisit(visit, onChanged: onChanged);
      } catch (_) {
        // One visit must not block the others.
      }
    }
  }
}
