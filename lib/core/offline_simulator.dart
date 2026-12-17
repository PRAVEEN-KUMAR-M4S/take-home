/// Debug control for the "Simulate offline" switch.
///
/// This is not a domain rule. The fake API implements it so a reviewer can
/// test offline behaviour without touching the phone's network. The UI depends
/// on this interface instead of the fake API class. A real API would not
/// implement it.
abstract interface class OfflineSimulator {
  bool get isOffline;
  set isOffline(bool value);
}
