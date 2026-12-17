import 'dart:async';

/// Gives the current time. Tests inject a fixed clock.
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Creates one-shot timers. Tests inject a fake and fire timers by hand.
abstract interface class TimerFactory {
  CancelToken create(Duration delay, void Function() callback);
}

abstract interface class CancelToken {
  void cancel();
}

class SystemTimerFactory implements TimerFactory {
  const SystemTimerFactory();

  @override
  CancelToken create(Duration delay, void Function() callback) =>
      _SystemTimer(Timer(delay, callback));
}

class _SystemTimer implements CancelToken {
  _SystemTimer(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}
