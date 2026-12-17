import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/clock.dart';
import 'core/connectivity.dart';
import 'core/constants.dart';
import 'core/offline_simulator.dart';
import 'core/theme.dart';
import 'features/visits/domain/visit_repository.dart';
import 'features/visits/presentation/screens/today_page.dart';
import 'features/visits/presentation/visits_cubit.dart';
import 'features/visits/sync/sync_service.dart';

class ShopVisitsApp extends StatefulWidget {
  const ShopVisitsApp({
    super.key,
    required this.repository,
    required this.syncService,
    required this.clock,
    required this.offlineSimulator,
    required this.connectivity,
  });

  final VisitRepository repository;
  final SyncService syncService;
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
    unawaited(widget.syncService.triggerSync());
    // Sync trigger: connectivity comes back.
    _connectivitySubscription = widget.connectivity.onRestored.listen(
      (_) => widget.syncService.triggerSync(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Sync trigger: the app comes back to the foreground.
    if (state == AppLifecycleState.resumed) {
      widget.syncService.triggerSync();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription.cancel();
    widget.connectivity.dispose();
    unawaited(widget.syncService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<VisitRepository>.value(value: widget.repository),
        RepositoryProvider<SyncService>.value(value: widget.syncService),
        RepositoryProvider<Clock>.value(value: widget.clock),
        RepositoryProvider<OfflineSimulator>.value(
          value: widget.offlineSimulator,
        ),
      ],
      child: BlocProvider<VisitsCubit>(
        create: (context) => VisitsCubit(
          repository: context.read<VisitRepository>(),
          syncService: context.read<SyncService>(),
          clock: context.read<Clock>(),
          offlineSimulator: context.read<OfflineSimulator>(),
        ),
        child: MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: const TodayPage(),
        ),
      ),
    );
  }
}
