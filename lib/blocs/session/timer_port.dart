/// Port for a periodic timer that the [SessionBloc] can start and stop
/// without knowing the concrete timer implementation.
abstract class TimerPort {
  void start(void Function() onTick);
  void stop();
}
