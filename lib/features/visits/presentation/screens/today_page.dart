import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock.dart';
import '../../domain/sync_status.dart';
import '../../domain/visit_repository.dart';
import '../../sync/sync_service.dart';
import '../visit_form_cubit.dart';
import 'visit_form_page.dart';
import '../visits_cubit.dart';
import '../visits_state.dart';
import '../widgets/visit_tile.dart';

/// Today's visits, newest first, with sync state and a debug offline switch.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  Future<void> _openForm(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => BlocProvider<VisitFormCubit>(
          create: (context) => VisitFormCubit(
            repository: context.read<VisitRepository>(),
            syncService: context.read<SyncService>(),
            clock: context.read<Clock>(),
          ),
          child: const VisitFormPage(),
        ),
      ),
    );
    if (!context.mounted) return;
    // Reload right away. The new visit shows even if sync has not started yet
    // or its first storage write fails.
    await context.read<VisitsCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VisitsCubit, VisitsState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text("Today's visits"),
            actions: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Simulate offline',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  Switch(
                    value: state.simulateOffline,
                    onChanged: (value) =>
                        context.read<VisitsCubit>().setSimulateOffline(value),
                  ),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            child: switch (state.status) {
              VisitsStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              VisitsStatus.failure => _LoadError(
                message: state.errorMessage ?? 'Could not load visits.',
                onRetry: () => context.read<VisitsCubit>().refresh(),
              ),
              VisitsStatus.ready => _VisitsBody(state: state),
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

  final VisitsState state;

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
            color: theme.colorScheme.secondaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Offline mode is on. New visits stay on this phone until you '
              'turn it off.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            waitCount == 0
                ? 'All of today\'s visits are synced'
                : '$waitCount waiting to sync',
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (state.olderUnsyncedCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
            child: Row(
              children: [
                const SizedBox(width: 8),
                const Icon(Icons.history, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${state.olderUnsyncedCount} unsynced from earlier days',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: cubit.syncNow,
                  child: const Text('Sync now'),
                ),
              ],
            ),
          ),
        Expanded(
          child: visits.isEmpty
              ? const _EmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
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
            Icon(
              Icons.storefront_outlined,
              size: 56,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text('No visits logged today', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Tap Log visit to record your first shop.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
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
