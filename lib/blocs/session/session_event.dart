import 'package:equatable/equatable.dart';
import '../../models/models.dart';

abstract class SessionEvent extends Equatable {
  const SessionEvent();

  @override
  List<Object?> get props => [];
}

class StartSession extends SessionEvent {
  final Program program;

  const StartSession(this.program);

  @override
  List<Object?> get props => [program];
}

class TickTimer extends SessionEvent {
  const TickTimer();
}

class UpdateSetLog extends SessionEvent {
  final String exerciseLogId;
  final SetLog setLog;

  const UpdateSetLog({required this.exerciseLogId, required this.setLog});

  @override
  List<Object?> get props => [exerciseLogId, setLog];
}

class CompleteSet extends SessionEvent {
  final String exerciseLogId;
  final int setNumber;
  final int actualReps;
  final double actualWeight;

  const CompleteSet({
    required this.exerciseLogId,
    required this.setNumber,
    required this.actualReps,
    required this.actualWeight,
  });

  @override
  List<Object?> get props => [
    exerciseLogId,
    setNumber,
    actualReps,
    actualWeight,
  ];
}

class FinishSession extends SessionEvent {
  const FinishSession();
}

class LoadSession extends SessionEvent {
  final String sessionId;

  const LoadSession(this.sessionId);

  @override
  List<Object?> get props => [sessionId];
}

class ResetSession extends SessionEvent {
  const ResetSession();
}

/// Signals intent to abandon the current session.
/// Unlike ResetSession, this is explicit user abandonment that doesn't
/// complete the session — progress is kept in DB as partial session.
class AbortSession extends SessionEvent {
  const AbortSession();
}

class AddSet extends SessionEvent {
  final String exerciseLogId;

  const AddSet(this.exerciseLogId);

  @override
  List<Object?> get props => [exerciseLogId];
}

class RemoveSet extends SessionEvent {
  final String exerciseLogId;
  final int setNumber;

  const RemoveSet({required this.exerciseLogId, required this.setNumber});

  @override
  List<Object?> get props => [exerciseLogId, setNumber];
}

class UndoCompleteSet extends SessionEvent {
  final String exerciseLogId;
  final int setNumber;

  const UndoCompleteSet({required this.exerciseLogId, required this.setNumber});

  @override
  List<Object?> get props => [exerciseLogId, setNumber];
}

/// Skips the active rest timer without starting the next set.
class SkipRest extends SessionEvent {
  const SkipRest();
}

/// Adjusts the target rest duration for the current or next rest period.
class AdjustRestDuration extends SessionEvent {
  final int seconds;

  const AdjustRestDuration(this.seconds);

  @override
  List<Object?> get props => [seconds];
}
