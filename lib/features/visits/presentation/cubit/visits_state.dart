import 'package:equatable/equatable.dart';

import '../../domain/entities/visit.dart';

enum VisitsStatus { loading, ready, failure }

enum VisitFormStatus { editing, saving, saved, error }

class VisitsState extends Equatable {
  const VisitsState({
    this.status = VisitsStatus.loading,
    this.todayVisits = const [],
    this.olderUnsyncedCount = 0,
    this.simulateOffline = false,
    this.errorMessage,
    this.shopName = '',
    this.outcome,
    this.note = '',
    this.formStatus = VisitFormStatus.editing,
    this.showValidationErrors = false,
    this.formErrorMessage,
  });

  final VisitsStatus status;

  /// Today's visits, newest first.
  final List<Visit> todayVisits;

  /// Unsynced visits from days before today. They are not in [todayVisits].
  final int olderUnsyncedCount;

  final bool simulateOffline;
  final String? errorMessage;

  final String shopName;
  final VisitOutcome? outcome;
  final String note;
  final VisitFormStatus formStatus;

  /// Errors show only after the first Save tap, not while the user types.
  final bool showValidationErrors;

  final String? formErrorMessage;

  /// Today's visits that the server does not have yet.
  int get unsyncedCount => todayVisits
      .where((visit) => visit.syncStatus != SyncStatus.synced)
      .length;

  String? get shopNameError => showValidationErrors && shopName.trim().isEmpty
      ? 'Enter the shop name'
      : null;

  String? get outcomeError =>
      showValidationErrors && outcome == null ? 'Choose an outcome' : null;

  bool get isFormValid => shopName.trim().isNotEmpty && outcome != null;

  /// Empty form for the next visit. The list part of the state is kept.
  VisitsState resetForm() {
    return VisitsState(
      status: status,
      todayVisits: todayVisits,
      olderUnsyncedCount: olderUnsyncedCount,
      simulateOffline: simulateOffline,
      errorMessage: errorMessage,
    );
  }

  VisitsState copyWith({
    VisitsStatus? status,
    List<Visit>? todayVisits,
    int? olderUnsyncedCount,
    bool? simulateOffline,
    String? errorMessage,
    bool clearError = false,
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    VisitFormStatus? formStatus,
    bool? showValidationErrors,
    String? formErrorMessage,
    bool clearFormError = false,
  }) {
    return VisitsState(
      status: status ?? this.status,
      todayVisits: todayVisits ?? this.todayVisits,
      olderUnsyncedCount: olderUnsyncedCount ?? this.olderUnsyncedCount,
      simulateOffline: simulateOffline ?? this.simulateOffline,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: note ?? this.note,
      formStatus: formStatus ?? this.formStatus,
      showValidationErrors: showValidationErrors ?? this.showValidationErrors,
      formErrorMessage: clearFormError
          ? null
          : (formErrorMessage ?? this.formErrorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    todayVisits,
    olderUnsyncedCount,
    simulateOffline,
    errorMessage,
    shopName,
    outcome,
    note,
    formStatus,
    showValidationErrors,
    formErrorMessage,
  ];
}
