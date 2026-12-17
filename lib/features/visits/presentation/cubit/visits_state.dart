import '../../domain/entities/visit.dart';

/// State of the today's visits screen.
sealed class VisitsState {
  const VisitsState();
}

final class VisitsLoading extends VisitsState {
  const VisitsLoading();
}

final class VisitsLoaded extends VisitsState {
  const VisitsLoaded({
    required this.todayVisits,
    required this.olderUnsyncedCount,
    required this.simulateOffline,
  });

  /// Today's visits, newest first.
  final List<Visit> todayVisits;

  /// Unsynced visits from days before today. They are not in [todayVisits].
  final int olderUnsyncedCount;

  final bool simulateOffline;

  /// Today's visits that the server does not have yet.
  int get unsyncedCount => todayVisits
      .where((visit) => visit.syncStatus != SyncStatus.synced)
      .length;
}

final class VisitsError extends VisitsState {
  const VisitsError(this.message);

  final String message;
}
