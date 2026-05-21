import 'package:equatable/equatable.dart';
import '../../models/models.dart';
import 'session_state.dart';

sealed class SessionOverlayState extends Equatable {
  const SessionOverlayState();

  @override
  List<Object?> get props => [];
}

class OverlayHidden extends SessionOverlayState {
  const OverlayHidden();
}

class OverlayVisible extends SessionOverlayState {
  final SessionActive session;

  const OverlayVisible(this.session);

  @override
  List<Object?> get props => [session];
}

class OverlayError extends SessionOverlayState {
  final String message;
  final Session? session;

  const OverlayError(this.message, {this.session});

  @override
  List<Object?> get props => [message, session];
}
