import 'package:flutter/material.dart';

import '../../domain/entities/visit.dart';

/// Small colored label for a visit's sync state.
class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, foreground, background) = switch (status) {
      SyncStatus.pending => (
        'Pending',
        Colors.grey.shade800,
        Colors.grey.shade200,
      ),
      SyncStatus.syncing => (
        'Syncing',
        Colors.blue.shade800,
        Colors.blue.shade100,
      ),
      SyncStatus.synced => (
        'Synced',
        Colors.green.shade800,
        Colors.green.shade100,
      ),
      SyncStatus.failed => ('Failed', Colors.red.shade800, Colors.red.shade100),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
