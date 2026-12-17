import 'package:flutter/material.dart';

import '../../domain/sync_status.dart';
import '../../domain/visit.dart';
import 'sync_status_chip.dart';

/// One visit in the today list: shop, outcome, note and sync state.
class VisitTile extends StatelessWidget {
  const VisitTile({super.key, required this.visit, this.onRetry});

  final Visit visit;

  /// Called when the user taps Retry on a failed visit.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final failed = visit.syncStatus == SyncStatus.failed;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    visit.shopName,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                SyncStatusChip(status: visit.syncStatus),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${visit.outcome.label} · ${_formatTime(visit.createdAt)}',
              style: theme.textTheme.bodySmall,
            ),
            if (visit.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(visit.note, style: theme.textTheme.bodyMedium),
            ],
            if (failed) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      visit.lastError ?? 'Sync failed',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(onPressed: onRetry, child: const Text('Retry')),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
