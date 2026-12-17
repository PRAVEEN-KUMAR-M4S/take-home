import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:take_home/core/network/api_client.dart';
import 'package:take_home/features/visits/domain/usecases/add_visit.dart';
import 'package:take_home/features/visits/domain/usecases/sync_visits.dart';
import 'package:take_home/features/visits/presentation/cubit/visits_cubit.dart';
import 'package:take_home/features/visits/presentation/screens/visit_form_screen.dart';

import 'support/fakes.dart';

/// Builds one cubit with fake dependencies, the same way main.dart wires it.
({VisitsCubit cubit, SyncVisits sync}) makeCubit({
  InMemoryVisitRepository? repository,
}) {
  final repo = repository ?? InMemoryVisitRepository();
  final clock = FixedClock(DateTime(2026, 12, 17, 9, 30));
  final api = ApiClient(delay: Duration.zero, failureRate: 0);
  final sync = SyncVisits(
    repository: repo,
    api: api,
    timers: FakeTimerFactory(),
  );
  final cubit = VisitsCubit(
    repository: repo,
    addVisit: AddVisit(repository: repo, clock: clock),
    syncVisits: sync,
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
}
