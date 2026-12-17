import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:take_home/features/visits/data/fake_visit_api.dart';
import 'package:take_home/features/visits/presentation/visit_form_cubit.dart';
import 'package:take_home/features/visits/presentation/screens/visit_form_page.dart';
import 'package:take_home/features/visits/sync/sync_service.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('double-tap on Save creates only one visit', (tester) async {
    final saveGate = Completer<void>();
    final repository = InMemoryVisitRepository(saveGate: saveGate);
    final sync = SyncService(
      repository: repository,
      api: FakeVisitApi(delay: Duration.zero, failureRate: 0),
      timers: FakeTimerFactory(),
    );
    final cubit = VisitFormCubit(
      repository: repository,
      syncService: sync,
      clock: FixedClock(DateTime(2026, 12, 17, 9, 30)),
    );
    addTearDown(() async {
      await cubit.close();
      await sync.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<VisitFormCubit>.value(
          value: cubit,
          child: const VisitFormPage(),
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
    final sync = SyncService(
      repository: repository,
      api: FakeVisitApi(delay: Duration.zero, failureRate: 0),
      timers: FakeTimerFactory(),
    );
    final cubit = VisitFormCubit(
      repository: repository,
      syncService: sync,
      clock: FixedClock(DateTime(2026, 12, 17, 9, 30)),
    );
    addTearDown(() async {
      await cubit.close();
      await sync.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<VisitFormCubit>.value(
          value: cubit,
          child: const VisitFormPage(),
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
