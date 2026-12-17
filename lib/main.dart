import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'core/clock.dart';
import 'core/connectivity.dart';
import 'core/network/api_client.dart';
import 'core/offline_simulator.dart';
import 'core/theme/app_theme.dart';
import 'features/visits/data/datasources/visit_local_datasource.dart';
import 'features/visits/data/repositories/visit_repository_impl.dart';
import 'features/visits/domain/repositories/visit_repository.dart';
import 'features/visits/domain/usecases/add_visit.dart';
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
  final syncVisits = SyncVisits(
    repository: repository,
    api: api,
    timers: const SystemTimerFactory(),
  );

  runApp(
    ShopVisitsApp(
      repository: repository,
      addVisit: AddVisit(repository: repository, clock: clock),
      syncVisits: syncVisits,
      clock: clock,
      offlineSimulator: api,
      connectivity: PlusConnectivityWatcher(),
    ),
  );
}

class ShopVisitsApp extends StatefulWidget {
  const ShopVisitsApp({
    super.key,
    required this.repository,
    required this.addVisit,
    required this.syncVisits,
    required this.clock,
    required this.offlineSimulator,
    required this.connectivity,
  });

  final VisitRepository repository;
  final AddVisit addVisit;
  final SyncVisits syncVisits;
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
    unawaited(widget.syncVisits.triggerSync());
    // Sync trigger: connectivity comes back.
    _connectivitySubscription = widget.connectivity.onRestored.listen(
      (_) => widget.syncVisits.triggerSync(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Sync trigger: the app comes back to the foreground.
    if (state == AppLifecycleState.resumed) {
      widget.syncVisits.triggerSync();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription.cancel();
    widget.connectivity.dispose();
    unawaited(widget.syncVisits.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<VisitRepository>.value(value: widget.repository),
        RepositoryProvider<AddVisit>.value(value: widget.addVisit),
        RepositoryProvider<SyncVisits>.value(value: widget.syncVisits),
        RepositoryProvider<Clock>.value(value: widget.clock),
        RepositoryProvider<OfflineSimulator>.value(
          value: widget.offlineSimulator,
        ),
      ],
      child: BlocProvider<VisitsCubit>(
        create: (context) => VisitsCubit(
          repository: context.read<VisitRepository>(),
          addVisit: context.read<AddVisit>(),
          syncVisits: context.read<SyncVisits>(),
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
