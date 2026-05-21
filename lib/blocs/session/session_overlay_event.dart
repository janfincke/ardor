import 'package:equatable/equatable.dart';

abstract class SessionOverlayEvent extends Equatable {
  const SessionOverlayEvent();

  @override
  List<Object?> get props => [];
}

class RouteChanged extends SessionOverlayEvent {
  final String path;

  const RouteChanged(this.path);

  @override
  List<Object?> get props => [path];
}

class FinishRequested extends SessionOverlayEvent {
  const FinishRequested();
}

class AbandonRequested extends SessionOverlayEvent {
  const AbandonRequested();
}

class RetryFinish extends SessionOverlayEvent {
  const RetryFinish();
}
