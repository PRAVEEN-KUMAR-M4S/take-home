import 'package:equatable/equatable.dart';

import '../domain/sync_status.dart';
import '../domain/visit.dart';

enum VisitsStatus { loading, ready, failure }

class VisitsState extends Equatable {
  const VisitsState({
    this.status = VisitsStatus.loading,
    this.todayVisits = const [],
    this.olderUnsyncedCount = 0,
    this.simulateOffline = false,
    this.errorMessage,
  });

  final VisitsStatus status;

  /// Today's visits, newest first.
  final List<Visit> todayVisits;

  /// Unsynced visits from days before today. They are not in [todayVisits].
  final int olderUnsyncedCount;

  final bool simulateOffline;
  final String? errorMessage;

  /// Today's visits that the server does not have yet.
  int get unsyncedCount => todayVisits
      .where((visit) => visit.syncStatus != SyncStatus.synced)
      .length;

  VisitsState copyWith({
    VisitsStatus? status,
    List<Visit>? todayVisits,
    int? olderUnsyncedCount,
    bool? simulateOffline,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VisitsState(
      status: status ?? this.status,
      todayVisits: todayVisits ?? this.todayVisits,
      olderUnsyncedCount: olderUnsyncedCount ?? this.olderUnsyncedCount,
      simulateOffline: simulateOffline ?? this.simulateOffline,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    todayVisits,
    olderUnsyncedCount,
    simulateOffline,
    errorMessage,
  ];
}
