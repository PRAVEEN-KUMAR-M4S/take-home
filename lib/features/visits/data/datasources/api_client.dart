import 'dart:math';

import '../../../../core/offline_simulator.dart';
import '../../domain/entities/visit.dart';
import '../../domain/visit_api.dart';

/// Defaults for the fake API that stands in for the backend.
const Duration defaultApiDelay = Duration(milliseconds: 700);
const double defaultApiFailureRate = 0.3;

/// Fake remote data source that implements the domain [VisitApi] interface.
/// It uses no network. It lives in the data layer, so core stays free of
/// feature imports.
///
/// - It waits [delay], so the "Syncing" state is visible in the UI.
/// - It fails with probability [failureRate].
/// - It is idempotent by visit id: a repeated id is accepted again, but the
///   fake server stores it only once.
class ApiClient implements VisitApi, OfflineSimulator {
  ApiClient({
    this.delay = defaultApiDelay,
    this.failureRate = defaultApiFailureRate,
    Random? random,
  }) : _random = random ?? Random();

  final Duration delay;
  final double failureRate;
  final Random _random;

  final Set<String> _storedIds = {};
  final List<String> _requests = [];

  /// Debug switch. When true, every call fails as if the phone has no network.
  @override
  bool isOffline = false;

  /// Every call that reached the API, in arrival order. Retries show up again.
  List<String> get requests => List.unmodifiable(_requests);

  /// Visits the fake server holds. Duplicates are ignored.
  Set<String> get storedIds => Set.unmodifiable(_storedIds);

  @override
  Future<void> send(Visit visit) async {
    await Future<void>.delayed(delay);
    _requests.add(visit.id);

    if (isOffline) {
      throw const ApiException('No network');
    }
    if (_random.nextDouble() < failureRate) {
      throw const ApiException('Server unavailable');
    }

    _storedIds.add(visit.id);
  }
}
