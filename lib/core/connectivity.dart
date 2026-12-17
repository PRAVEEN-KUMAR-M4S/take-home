import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Emits once each time the phone goes from offline back to online.
///
/// This is only a hint that a sync may work now. The API result decides
/// whether a visit is synced.
abstract interface class ConnectivityWatcher {
  Stream<void> get onRestored;

  Future<void> dispose();
}

class PlusConnectivityWatcher implements ConnectivityWatcher {
  PlusConnectivityWatcher({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    _subscription = _connectivity.onConnectivityChanged.listen(_onChange);
  }

  final Connectivity _connectivity;
  final StreamController<void> _onRestored = StreamController<void>.broadcast();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;

  // Starts as offline so the first online event also counts as a trigger.
  // An extra sync trigger is harmless: synced visits are skipped.
  bool _wasOnline = false;

  @override
  Stream<void> get onRestored => _onRestored.stream;

  void _onChange(List<ConnectivityResult> results) {
    final online = results.any((result) => result != ConnectivityResult.none);
    if (online && !_wasOnline) {
      _onRestored.add(null);
    }
    _wasOnline = online;
  }

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    await _onRestored.close();
  }
}
