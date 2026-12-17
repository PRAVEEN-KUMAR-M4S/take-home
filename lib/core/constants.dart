// App-wide fixed values.

const String appName = 'Shop Visits';
const String visitsBoxName = 'visits';

/// Defaults for the fake API that stands in for the backend.
const Duration fakeApiDelay = Duration(milliseconds: 700);
const double fakeApiFailureRate = 0.3;

/// Retry backoff: 2s, 4s, 8s, ... capped at 60s.
const Duration defaultInitialRetryDelay = Duration(seconds: 2);
const Duration defaultMaxRetryDelay = Duration(seconds: 60);
