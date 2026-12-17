import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/visit.dart';
import '../cubit/visits_cubit.dart';
import '../cubit/visits_state.dart';
import '../widgets/visit_tile.dart';
import 'visit_form_screen.dart';

/// Today's visits, newest first, with sync state and a debug offline switch.
class TodayVisitsScreen extends StatelessWidget {
  const TodayVisitsScreen({super.key});

  Future<void> _openForm(BuildContext context) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const VisitFormScreen()));
    if (!context.mounted) return;
    // Reload right away. The new visit shows even if sync has not started yet
    // or its first storage write fails.
    await context.read<VisitsCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VisitsCubit, VisitsState>(
      builder: (context, state) {
        final theme = Theme.of(context);
        final simulateOffline = state is VisitsLoaded && state.simulateOffline;

        return Scaffold(
          appBar: AppBar(
            title: const Text("Today's visits"),
            actions: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  color: simulateOffline
                      ? theme.colorScheme.errorContainer.withValues(alpha: 0.7)
                      : theme.colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.7,
                        ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Simulate offline',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: simulateOffline
                            ? theme.colorScheme.onErrorContainer
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Switch(
                      value: simulateOffline,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (value) =>
                          context.read<VisitsCubit>().setSimulateOffline(value),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
          body: SafeArea(
            child: switch (state) {
              VisitsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              VisitsError(:final message) => _LoadError(
                message: message,
                onRetry: () => context.read<VisitsCubit>().refresh(),
              ),
              VisitsLoaded() => _VisitsBody(state: state),
            },
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Log visit'),
          ),
        );
      },
    );
  }
}

class _VisitsBody extends StatelessWidget {
  const _VisitsBody({required this.state});

  final VisitsLoaded state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<VisitsCubit>();
    final visits = state.todayVisits;
    final waitCount = state.unsyncedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.simulateOffline)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 18,
                  color: theme.colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Offline mode is on. New visits stay on this phone until '
                    'you turn it off.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: _SummaryCard(waitCount: waitCount),
        ),
        if (state.olderUnsyncedCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${state.olderUnsyncedCount} unsynced from earlier days',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: cubit.syncNow,
                      child: const Text('Sync now'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: visits.isEmpty
              ? const _EmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
                  itemCount: visits.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final visit = visits[index];
                    return VisitTile(
                      visit: visit,
                      onRetry: visit.syncStatus == SyncStatus.failed
                          ? () => cubit.syncNow()
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.waitCount});

  final int waitCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final allSynced = waitCount == 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: allSynced
            ? colorScheme.primaryContainer.withValues(alpha: 0.55)
            : colorScheme.secondaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: allSynced ? colorScheme.primary : colorScheme.secondary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              allSynced ? Icons.cloud_done_rounded : Icons.sync_rounded,
              size: 22,
              color: allSynced
                  ? colorScheme.onPrimary
                  : colorScheme.onSecondary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  allSynced
                      ? "All of today's visits are synced"
                      : '$waitCount waiting to sync',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  allSynced
                      ? 'Saved on this phone and sent to the server.'
                      : 'Saved on this phone. Sync runs in the background.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.6,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.storefront_outlined,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No visits logged today',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap Log visit to record your first shop.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 34,
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
