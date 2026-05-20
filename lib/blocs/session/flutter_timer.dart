import 'dart:async';
import 'timer_port.dart';

/// Adapter that implements [TimerPort] using Dart's [Timer.periodic].
class FlutterTimer implements TimerPort {
  Timer? _timer;

  @override
  void start(void Function() onTick) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => onTick());
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
