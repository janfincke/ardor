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
  final Set<String> expandedExerciseIds;

  const SessionActive({
    required this.session,
    required this.elapsedSeconds,
    required this.expandedExerciseIds,
  });

  SessionActive copyWith({
    Session? session,
    int? elapsedSeconds,
    Set<String>? expandedExerciseIds,
  }) {
    return SessionActive(
      session: session ?? this.session,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      expandedExerciseIds: expandedExerciseIds ?? this.expandedExerciseIds,
    );
  }

  String get formattedTime {
    final minutes = elapsedSeconds ~/ 60;
    final seconds = elapsedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  List<Object?> get props => [session, elapsedSeconds, expandedExerciseIds];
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
