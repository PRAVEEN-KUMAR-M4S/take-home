import 'package:equatable/equatable.dart';

import '../domain/visit.dart';

enum VisitFormStatus { editing, saving, saved, error }

class VisitFormState extends Equatable {
  const VisitFormState({
    this.shopName = '',
    this.outcome,
    this.note = '',
    this.status = VisitFormStatus.editing,
    this.showValidationErrors = false,
    this.errorMessage,
  });

  final String shopName;
  final VisitOutcome? outcome;
  final String note;
  final VisitFormStatus status;

  /// Errors show only after the first Save tap, not while the user types.
  final bool showValidationErrors;

  final String? errorMessage;

  String? get shopNameError => showValidationErrors && shopName.trim().isEmpty
      ? 'Enter the shop name'
      : null;

  String? get outcomeError =>
      showValidationErrors && outcome == null ? 'Choose an outcome' : null;

  bool get isValid => shopName.trim().isNotEmpty && outcome != null;

  VisitFormState copyWith({
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    VisitFormStatus? status,
    bool? showValidationErrors,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VisitFormState(
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: note ?? this.note,
      status: status ?? this.status,
      showValidationErrors: showValidationErrors ?? this.showValidationErrors,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    shopName,
    outcome,
    note,
    status,
    showValidationErrors,
    errorMessage,
  ];
}
