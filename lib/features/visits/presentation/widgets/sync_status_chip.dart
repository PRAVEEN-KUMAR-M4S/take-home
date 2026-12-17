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
        const Color(0xFF545E6B),
        const Color(0xFFE8ECF0),
      ),
      SyncStatus.syncing => (
        'Syncing',
        const Color(0xFF1D5FA8),
        const Color(0xFFDCEBFF),
      ),
      SyncStatus.synced => (
        'Synced',
        const Color(0xFF1E7A4C),
        const Color(0xFFDDF3E4),
      ),
      SyncStatus.failed => (
        'Failed',
        const Color(0xFFB3261E),
        const Color(0xFFFBE0DE),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
