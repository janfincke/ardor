import 'package:ardor/blocs/session/timer_port.dart';

/// Test double for [TimerPort] that records start/stop calls
/// and allows manual ticking.
class FakeTimer implements TimerPort {
  void Function()? _onTick;
  bool _isRunning = false;

  bool get isRunning => _isRunning;

  @override
  void start(void Function() onTick) {
    _onTick = onTick;
    _isRunning = true;
  }

  @override
  void stop() {
    _isRunning = false;
  }

  /// Simulates a timer tick. Does nothing if [start] was not called.
  void tick() {
    _onTick?.call();
  }
}
