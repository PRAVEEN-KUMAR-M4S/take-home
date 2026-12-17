import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:take_home/core/error/failures.dart';
import 'package:take_home/features/visits/data/datasources/api_client.dart';
import 'package:take_home/features/visits/domain/entities/visit.dart';
import 'package:take_home/features/visits/domain/repositories/visit_repository.dart';
import 'package:take_home/features/visits/domain/sync_scheduler.dart';
import 'package:take_home/features/visits/domain/usecases/add_visit.dart';
import 'package:take_home/features/visits/domain/usecases/get_visits.dart';
import 'package:take_home/features/visits/domain/usecases/reset_syncing_visits.dart';
import 'package:take_home/features/visits/domain/usecases/send_visit.dart';
import 'package:take_home/features/visits/domain/usecases/sync_visits.dart';
import 'package:take_home/features/visits/presentation/cubit/visits_cubit.dart';
import 'package:take_home/features/visits/presentation/screens/visit_form_screen.dart';

import 'support/fakes.dart';

/// Repository whose save always fails.
class _FailingRepository implements VisitRepository {
  @override
  Future<List<Visit>> getAll() async => const [];

  @override
  Future<void> save(Visit visit) async {
    throw const Failure('Could not save the visit on this phone. Try again.');
  }

  @override
  Future<void> resetSyncingToPending() async {}
}

/// Builds one cubit with fake dependencies, the same way main.dart wires it.
({VisitsCubit cubit, SyncScheduler sync}) makeCubit({
  VisitRepository? repository,
}) {
  final repo = repository ?? InMemoryVisitRepository();
  final clock = FixedClock(DateTime(2026, 12, 17, 9, 30));
  final api = ApiClient(delay: Duration.zero, failureRate: 0);
  final getVisits = GetVisits(repository: repo);
  final sync = SyncScheduler(
    getVisits: getVisits,
    syncVisits: SyncVisits(
      getVisits: getVisits,
      sendVisit: SendVisit(repository: repo, api: api),
    ),
    resetSyncingVisits: ResetSyncingVisits(repository: repo),
    timers: FakeTimerFactory(),
  );
  final cubit = VisitsCubit(
    getVisits: getVisits,
    addVisit: AddVisit(repository: repo, clock: clock),
    syncScheduler: sync,
    clock: clock,
    offlineSimulator: api,
  );
  return (cubit: cubit, sync: sync);
}

void main() {
  testWidgets('double-tap on Save creates only one visit', (tester) async {
    final saveGate = Completer<void>();
    final repository = InMemoryVisitRepository(saveGate: saveGate);
    final (:cubit, :sync) = makeCubit(repository: repository);
    addTearDown(() async {
      await cubit.close();
      await sync.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<VisitsCubit>.value(
          value: cubit,
          child: const VisitFormScreen(),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('shopNameField')),
      'Corner Bakery',
    );
    await tester.tap(find.text('Order placed'));
    await tester.pump();

    // Two taps before the first save finishes. The first save is held open by
    // saveGate, so the button is still enabled for the second tap.
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pump();
    saveGate.complete();
    await tester.pumpAndSettle();

    final visits = await repository.getAll();
    expect(visits, hasLength(1));
    expect(visits.single.shopName, 'Corner Bakery');
  });

  testWidgets('Save shows errors when shop name or outcome is missing', (
    tester,
  ) async {
    final repository = InMemoryVisitRepository();
    final (:cubit, :sync) = makeCubit(repository: repository);
    addTearDown(() async {
      await cubit.close();
      await sync.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<VisitsCubit>.value(
          value: cubit,
          child: const VisitFormScreen(),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pump();

    expect(find.text('Enter the shop name'), findsOneWidget);
    expect(find.text('Choose an outcome'), findsOneWidget);
    expect(await repository.getAll(), isEmpty);
  });

  testWidgets('save failure shows an error and keeps the input', (
    tester,
  ) async {
    final (:cubit, :sync) = makeCubit(repository: _FailingRepository());
    addTearDown(() async {
      await cubit.close();
      await sync.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<VisitsCubit>.value(
          value: cubit,
          child: const VisitFormScreen(),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('shopNameField')),
      'Corner Bakery',
    );
    await tester.tap(find.text('Order placed'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not save the visit on this phone. Try again.'),
      findsOneWidget,
    );
    expect(find.byType(VisitFormScreen), findsOneWidget);
    expect(find.text('Corner Bakery'), findsOneWidget);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Order placed'),
    );
    expect(chip.selected, isTrue);
  });
}
