import 'package:equatable/equatable.dart';
import '../../models/models.dart';

abstract class SessionState extends Equatable {
  const SessionState();

  @override
  List<Object?> get props => [];
}

class SessionInitial extends SessionState {
  const SessionInitial();
}

class SessionLoading extends SessionState {
  const SessionLoading();
}

class SessionActive extends SessionState {
  final Session session;
  final int elapsedSeconds;

  const SessionActive({required this.session, required this.elapsedSeconds});

  SessionActive copyWith({Session? session, int? elapsedSeconds}) {
    return SessionActive(
      session: session ?? this.session,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
    );
  }

  String get formattedTime {
    final minutes = elapsedSeconds ~/ 60;
    final seconds = elapsedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Seconds remaining in the current rest period, or null if no rest timer.
  int? get restRemainingSeconds {
    final started = session.restStartedAt;
    final duration = session.restDurationSeconds;
    if (started == null || duration == null) return null;
    final elapsed = DateTime.now().difference(started).inSeconds;
    return duration - elapsed;
  }

  /// True when the rest timer has reached or passed zero.
  bool get isRestOver {
    final remaining = restRemainingSeconds;
    return remaining != null && remaining <= 0;
  }

  @override
  List<Object?> get props => [session, elapsedSeconds];
}

class SessionCompleted extends SessionState {
  final Session session;

  const SessionCompleted(this.session);

  @override
  List<Object?> get props => [session];
}

class SessionError extends SessionState {
  final String message;

  const SessionError(this.message);

  @override
  List<Object?> get props => [message];
}
