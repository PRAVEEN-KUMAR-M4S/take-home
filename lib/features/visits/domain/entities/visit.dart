import 'package:equatable/equatable.dart';

/// Where a visit is in the sync flow.
///
/// pending -> syncing -> synced
///                    \-> failed -> syncing (retry) ...
enum SyncStatus { pending, syncing, synced, failed }

enum VisitOutcome {
  orderPlaced('Order placed'),
  followUp('Follow up'),
  noOrder('No order'),
  shopClosed('Shop closed');

  const VisitOutcome(this.label);

  final String label;
}

/// One logged shop visit, as stored on the phone.
class Visit extends Equatable {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    required this.syncStatus,
    this.attemptCount = 0,
    this.lastError,
  });

  /// UUID made on the device. It is the storage key and the idempotency key.
  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;
  final SyncStatus syncStatus;

  /// How many times sync has tried to send this visit.
  final int attemptCount;
  final String? lastError;

  Visit copyWith({
    SyncStatus? syncStatus,
    int? attemptCount,
    String? lastError,
    bool clearLastError = false,
  }) {
    return Visit(
      id: id,
      shopName: shopName,
      outcome: outcome,
      note: note,
      createdAt: createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      attemptCount: attemptCount ?? this.attemptCount,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }

  @override
  List<Object?> get props => [
    id,
    shopName,
    outcome,
    note,
    createdAt,
    syncStatus,
    attemptCount,
    lastError,
  ];
}
