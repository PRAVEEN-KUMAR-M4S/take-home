import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'core/clock.dart';
import 'core/connectivity.dart';
import 'core/offline_simulator.dart';
import 'core/theme/app_theme.dart';
import 'features/visits/data/datasources/api_client.dart';
import 'features/visits/data/datasources/visit_local_datasource.dart';
import 'features/visits/data/repositories/visit_repository_impl.dart';
import 'features/visits/domain/sync_scheduler.dart';
import 'features/visits/domain/usecases/add_visit.dart';
import 'features/visits/domain/usecases/get_visits.dart';
import 'features/visits/domain/usecases/reset_syncing_visits.dart';
import 'features/visits/domain/usecases/send_visit.dart';
import 'features/visits/domain/usecases/sync_visits.dart';
import 'features/visits/presentation/cubit/visits_cubit.dart';
import 'features/visits/presentation/screens/today_visits_screen.dart';

const String appName = 'Shop Visits';

/// Composition root: creates all real objects and injects them into the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final box = await Hive.openBox<dynamic>(visitsBoxName);

  const clock = SystemClock();
  final repository = VisitRepositoryImpl(VisitLocalDataSource(box));
  final api = ApiClient();
  final getVisits = GetVisits(repository: repository);
  final scheduler = SyncScheduler(
    getVisits: getVisits,
    syncVisits: SyncVisits(
      getVisits: getVisits,
      sendVisit: SendVisit(repository: repository, api: api),
    ),
    resetSyncingVisits: ResetSyncingVisits(repository: repository),
    timers: const SystemTimerFactory(),
  );

  runApp(
    ShopVisitsApp(
      getVisits: getVisits,
      addVisit: AddVisit(repository: repository, clock: clock),
      scheduler: scheduler,
      clock: clock,
      offlineSimulator: api,
      connectivity: PlusConnectivityWatcher(),
    ),
  );
}

class ShopVisitsApp extends StatefulWidget {
  const ShopVisitsApp({
    super.key,
    required this.getVisits,
    required this.addVisit,
    required this.scheduler,
    required this.clock,
    required this.offlineSimulator,
    required this.connectivity,
  });

  final GetVisits getVisits;
  final AddVisit addVisit;
  final SyncScheduler scheduler;
  final Clock clock;
  final OfflineSimulator offlineSimulator;
  final ConnectivityWatcher connectivity;

  @override
  State<ShopVisitsApp> createState() => _ShopVisitsAppState();
}

class _ShopVisitsAppState extends State<ShopVisitsApp>
    with WidgetsBindingObserver {
  late final StreamSubscription<void> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Sync trigger: app start.
    unawaited(widget.scheduler.triggerSync());
    // Sync trigger: connectivity comes back.
    _connectivitySubscription = widget.connectivity.onRestored.listen(
      (_) => widget.scheduler.triggerSync(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Sync trigger: the app comes back to the foreground.
    if (state == AppLifecycleState.resumed) {
      widget.scheduler.triggerSync();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription.cancel();
    widget.connectivity.dispose();
    unawaited(widget.scheduler.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<GetVisits>.value(value: widget.getVisits),
        RepositoryProvider<AddVisit>.value(value: widget.addVisit),
        RepositoryProvider<SyncScheduler>.value(value: widget.scheduler),
        RepositoryProvider<Clock>.value(value: widget.clock),
        RepositoryProvider<OfflineSimulator>.value(
          value: widget.offlineSimulator,
        ),
      ],
      child: BlocProvider<VisitsCubit>(
        create: (context) => VisitsCubit(
          getVisits: context.read<GetVisits>(),
          addVisit: context.read<AddVisit>(),
          syncScheduler: context.read<SyncScheduler>(),
          clock: context.read<Clock>(),
          offlineSimulator: context.read<OfflineSimulator>(),
        ),
        child: MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: const TodayVisitsScreen(),
        ),
      ),
    );
  }
}
