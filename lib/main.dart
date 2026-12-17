import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/clock.dart';
import 'core/connectivity.dart';
import 'core/constants.dart';
import 'features/visits/data/fake_visit_api.dart';
import 'features/visits/data/hive_visit_data_source.dart';
import 'features/visits/data/hive_visit_repository.dart';
import 'features/visits/sync/sync_service.dart';

/// Composition root: builds the real objects and gives them to the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final box = await Hive.openBox<dynamic>(visitsBoxName);

  final repository = HiveVisitRepository(HiveVisitDataSource(box));
  final api = FakeVisitApi();

  runApp(
    ShopVisitsApp(
      repository: repository,
      syncService: SyncService(
        repository: repository,
        api: api,
        timers: const SystemTimerFactory(),
      ),
      clock: const SystemClock(),
      offlineSimulator: api,
      connectivity: PlusConnectivityWatcher(),
    ),
  );
}
