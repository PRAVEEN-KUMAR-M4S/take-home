import 'package:flutter_test/flutter_test.dart';
import 'package:take_home/features/visits/data/datasources/api_client.dart';
import 'package:take_home/features/visits/domain/entities/visit.dart';
import 'package:take_home/features/visits/domain/sync_scheduler.dart';
import 'package:take_home/features/visits/domain/usecases/get_visits.dart';
import 'package:take_home/features/visits/domain/usecases/reset_syncing_visits.dart';
import 'package:take_home/features/visits/domain/usecases/send_visit.dart';
import 'package:take_home/features/visits/domain/usecases/sync_visits.dart';
import 'package:take_home/features/visits/domain/visit_api.dart';

import 'support/fakes.dart';

Visit makeVisit({
  String id = 'visit-1',
  DateTime? createdAt,
  SyncStatus syncStatus = SyncStatus.pending,
  int attemptCount = 0,
}) {
  return Visit(
    id: id,
    shopName: 'Corner Bakery',
    outcome: VisitOutcome.orderPlaced,
    note: '',
    createdAt: createdAt ?? DateTime(2026, 12, 17, 9),
    syncStatus: syncStatus,
    attemptCount: attemptCount,
  );
}

/// Fails only for one visit id, so the other visits can pass.
class _FailOneVisitApi implements VisitApi {
  @override
  Future<void> send(Visit visit) async {
    if (visit.id == 'bad') throw const ApiException('Rejected');
  }
}

/// Builds the scheduler with the real use cases, as main.dart does.
SyncScheduler makeScheduler({
  required InMemoryVisitRepository repository,
  required VisitApi api,
  required FakeTimerFactory timers,
}) {
  final getVisits = GetVisits(repository: repository);
  return SyncScheduler(
    getVisits: getVisits,
    syncVisits: SyncVisits(
      getVisits: getVisits,
      sendVisit: SendVisit(repository: repository, api: api),
    ),
    resetSyncingVisits: ResetSyncingVisits(repository: repository),
    timers: timers,
  );
}

void main() {
  test('success marks a visit synced', () async {
    final repository = InMemoryVisitRepository(initial: [makeVisit()]);
    final api = ApiClient(delay: Duration.zero, failureRate: 0);
    final timers = FakeTimerFactory();
    final sync = makeScheduler(
      repository: repository,
      api: api,
      timers: timers,
    );

    await sync.triggerSync();

    final saved = (await repository.getAll()).single;
    expect(saved.syncStatus, SyncStatus.synced);
    expect(saved.attemptCount, 1);
    expect(saved.lastError, isNull);
    expect(api.storedIds, {'visit-1'});
    expect(timers.active, isEmpty);
  });

  test(
    'failure marks a visit failed, keeps it, and a later retry succeeds',
    () async {
      final repository = InMemoryVisitRepository(initial: [makeVisit()]);
      final api = ApiClient(delay: Duration.zero, failureRate: 0)
        ..isOffline = true;
      final timers = FakeTimerFactory();
      final sync = makeScheduler(
        repository: repository,
        api: api,
        timers: timers,
      );

      await sync.triggerSync();

      final failed = (await repository.getAll()).single;
      expect(failed.syncStatus, SyncStatus.failed);
      expect(failed.attemptCount, 1);
      expect(failed.lastError, 'No network (simulated offline)');
      expect(timers.active.single.delay, const Duration(seconds: 2));

      // The retry timer fires while the phone is still offline.
      timers.active.single.fire();
      await pumpEventQueue();

      final failedAgain = (await repository.getAll()).single;
      expect(failedAgain.syncStatus, SyncStatus.failed);
      expect(failedAgain.attemptCount, 2);
      expect(timers.active.single.delay, const Duration(seconds: 4));

      // The phone is online again. The timer retries and the visit is synced.
      api.isOffline = false;
      timers.active.single.fire();
      await pumpEventQueue();

      final synced = (await repository.getAll()).single;
      expect(synced.syncStatus, SyncStatus.synced);
      expect(synced.attemptCount, 3);
      expect(synced.lastError, isNull);
      expect(api.storedIds, {'visit-1'});
      expect(timers.active, isEmpty);
    },
  );

  test('backoff doubles from 2s and is capped at 60s', () async {
    final repository = InMemoryVisitRepository(initial: [makeVisit()]);
    final api = ApiClient(delay: Duration.zero, failureRate: 0)
      ..isOffline = true;
    final timers = FakeTimerFactory();
    final sync = makeScheduler(
      repository: repository,
      api: api,
      timers: timers,
    );

    final delays = <Duration>[];
    for (var i = 0; i < 8; i++) {
      await sync.triggerSync();
      delays.add(timers.active.single.delay);
    }

    expect(delays, const [
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
      Duration(seconds: 16),
      Duration(seconds: 32),
      Duration(seconds: 60),
      Duration(seconds: 60),
      Duration(seconds: 60),
    ]);
    expect((await repository.getAll()).single.attemptCount, 8);
  });

  test('syncs unsynced visits oldest first, including earlier days', () async {
    final repository = InMemoryVisitRepository(
      initial: [
        makeVisit(id: 'newest', createdAt: DateTime(2026, 12, 17, 9)),
        makeVisit(id: 'oldest', createdAt: DateTime(2026, 12, 15, 9)),
        makeVisit(id: 'middle', createdAt: DateTime(2026, 12, 16, 9)),
        makeVisit(
          id: 'done',
          createdAt: DateTime(2026, 12, 14, 9),
          syncStatus: SyncStatus.synced,
        ),
      ],
    );
    final api = ApiClient(delay: Duration.zero, failureRate: 0);
    final sync = makeScheduler(
      repository: repository,
      api: api,
      timers: FakeTimerFactory(),
    );

    await sync.triggerSync();

    expect(api.requests, ['oldest', 'middle', 'newest']);
    expect(api.storedIds, {'oldest', 'middle', 'newest'});
    expect(
      (await repository.getAll()).map((visit) => visit.syncStatus),
      everyElement(SyncStatus.synced),
    );
  });

  test('a failure on one visit does not block the others', () async {
    final repository = InMemoryVisitRepository(
      initial: [
        makeVisit(id: 'bad', createdAt: DateTime(2026, 12, 17, 9)),
        makeVisit(id: 'good', createdAt: DateTime(2026, 12, 17, 10)),
      ],
    );
    final timers = FakeTimerFactory();
    final sync = makeScheduler(
      repository: repository,
      api: _FailOneVisitApi(),
      timers: timers,
    );

    await sync.triggerSync();

    final visits = await repository.getAll();
    expect(visits[0].syncStatus, SyncStatus.failed);
    expect(visits[0].lastError, 'Rejected');
    expect(visits[1].syncStatus, SyncStatus.synced);
    // The failed visit is still kept and has a retry timer.
    expect(timers.active.single.delay, defaultInitialRetryDelay);
  });

  test('concurrent triggers do not send the same visit twice', () async {
    final repository = InMemoryVisitRepository(initial: [makeVisit()]);
    final api = GatedVisitApi();
    final sync = makeScheduler(
      repository: repository,
      api: api,
      timers: FakeTimerFactory(),
    );

    final firstPass = sync.triggerSync();
    await pumpEventQueue(); // The pass is now inside api.send.
    expect((await repository.getAll()).single.syncStatus, SyncStatus.syncing);

    // Two more triggers arrive while the first pass is still running.
    final second = sync.triggerSync();
    final third = sync.triggerSync();
    api.releaseAll();
    await Future.wait([firstPass, second, third]);

    expect(api.requests, ['visit-1']);
    expect((await repository.getAll()).single.syncStatus, SyncStatus.synced);
  });

  test(
    'a visit saved during a pass is picked up before the pass ends',
    () async {
      final repository = InMemoryVisitRepository(initial: [makeVisit()]);
      final api = GatedVisitApi();
      final sync = makeScheduler(
        repository: repository,
        api: api,
        timers: FakeTimerFactory(),
      );

      final pass = sync.triggerSync();
      await pumpEventQueue();
      expect(api.requests, ['visit-1']);

      // A new visit is saved while visit-1 is on the wire.
      await repository.save(
        makeVisit(id: 'visit-2', createdAt: DateTime(2026, 12, 17, 10)),
      );
      sync.triggerSync(); // The cubit does this after a save.
      api.releaseAll();
      await pumpEventQueue();
      api.releaseAll(); // Release the send for visit-2 in the second run.
      await pass;

      expect(api.requests, ['visit-1', 'visit-2']);
      final visits = await repository.getAll();
      expect(visits.map((visit) => visit.syncStatus), [
        SyncStatus.synced,
        SyncStatus.synced,
      ]);
    },
  );

  test(
    'a visit left syncing by a killed app is recovered on restart',
    () async {
      final repository = InMemoryVisitRepository(
        initial: [makeVisit(syncStatus: SyncStatus.syncing, attemptCount: 1)],
      );
      final api = ApiClient(delay: Duration.zero, failureRate: 0);
      final timers = FakeTimerFactory();

      // A new scheduler stands for a fresh app start.
      final sync = makeScheduler(
        repository: repository,
        api: api,
        timers: timers,
      );

      await sync.triggerSync();

      expect(repository.resetSyncingCalls, 1);
      final saved = (await repository.getAll()).single;
      expect(saved.syncStatus, SyncStatus.synced);
      expect(saved.attemptCount, 2);
      expect(api.storedIds, {'visit-1'});

      // Recovery runs only on the first pass of this scheduler.
      await sync.triggerSync();
      expect(repository.resetSyncingCalls, 1);
    },
  );
}
