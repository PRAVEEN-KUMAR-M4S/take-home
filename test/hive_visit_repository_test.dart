import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:take_home/core/constants.dart';
import 'package:take_home/features/visits/data/hive_visit_data_source.dart';
import 'package:take_home/features/visits/data/hive_visit_repository.dart';
import 'package:take_home/features/visits/domain/sync_status.dart';
import 'package:take_home/features/visits/domain/visit.dart';

Visit makeVisit({
  String id = 'visit-1',
  DateTime? createdAt,
  SyncStatus syncStatus = SyncStatus.pending,
  int attemptCount = 0,
  String? lastError,
}) {
  return Visit(
    id: id,
    shopName: 'Corner Bakery',
    outcome: VisitOutcome.orderPlaced,
    note: 'Left a price list.',
    createdAt: createdAt ?? DateTime(2026, 12, 17, 9, 30),
    syncStatus: syncStatus,
    attemptCount: attemptCount,
    lastError: lastError,
  );
}

Future<HiveVisitRepository> openRepository() async {
  final box = await Hive.openBox<dynamic>(visitsBoxName);
  return HiveVisitRepository(HiveVisitDataSource(box));
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('visits_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('a saved visit survives closing and reopening the Hive box', () async {
    final visit = makeVisit(lastError: 'Server unavailable (fake failure)');
    final repository = await openRepository();
    await repository.save(visit);
    await Hive.close();

    final reopened = await openRepository();
    final visits = await reopened.getAll();

    expect(visits, [visit]);
  });

  test('getAll returns visits oldest first', () async {
    final repository = await openRepository();
    await repository.save(
      makeVisit(id: 'new', createdAt: DateTime(2026, 12, 17, 11)),
    );
    await repository.save(
      makeVisit(id: 'old', createdAt: DateTime(2026, 12, 16, 11)),
    );

    final visits = await repository.getAll();

    expect(visits.map((visit) => visit.id), ['old', 'new']);
  });

  test('saving the same id again replaces the visit', () async {
    final repository = await openRepository();
    final visit = makeVisit();
    await repository.save(visit);
    await repository.save(visit.copyWith(syncStatus: SyncStatus.synced));

    final visits = await repository.getAll();

    expect(visits, hasLength(1));
    expect(visits.single.syncStatus, SyncStatus.synced);
  });

  test('resetSyncingToPending only changes visits left in syncing', () async {
    final repository = await openRepository();
    await repository.save(
      makeVisit(id: 'stuck', syncStatus: SyncStatus.syncing),
    );
    await repository.save(
      makeVisit(
        id: 'failed',
        createdAt: DateTime(2026, 12, 17, 10),
        syncStatus: SyncStatus.failed,
      ),
    );

    await repository.resetSyncingToPending();

    final visits = await repository.getAll();
    expect(visits[0].syncStatus, SyncStatus.pending);
    expect(visits[1].syncStatus, SyncStatus.failed);
  });
}
