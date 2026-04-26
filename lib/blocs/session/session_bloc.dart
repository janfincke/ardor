import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';
import 'session_event.dart';
import 'session_state.dart';

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  final SessionRepository _sessionRepository;
  final Uuid _uuid = const Uuid();
  Timer? _timer;

  SessionBloc({SessionRepository? sessionRepository})
    : _sessionRepository = sessionRepository ?? SessionRepository(),
      super(const SessionInitial()) {
    on<StartSession>(_onStartSession);
    on<LoadSession>(_onLoadSession);
    on<TickTimer>(_onTickTimer);
    on<UpdateSetLog>(_onUpdateSetLog);
    on<CompleteSet>(_onCompleteSet);
    on<ExpandExercise>(_onExpandExercise);
    on<CollapseExercise>(_onCollapseExercise);
    on<FinishSession>(_onFinishSession);
    on<ResetSession>(_onResetSession);
    on<AbortSession>(_onAbortSession);
    on<AddSet>(_onAddSet);
    on<RemoveSet>(_onRemoveSet);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      add(const TickTimer());
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _onStartSession(
    StartSession event,
    Emitter<SessionState> emit,
  ) async {
    emit(const SessionLoading());

    try {
      final sessionId = _uuid.v4();
      final exerciseLogs = event.program.exercises.map((exercise) {
        final exerciseLogId = _uuid.v4();
        int setNumber = 1;
        final setLogs = exercise.sets.map((set) {
          return SetLog(
            id: _uuid.v4(),
            setNumber: setNumber++,
            targetReps: set.reps,
            actualReps: set.reps,
            targetWeight: set.weight ?? 0,
            actualWeight: set.weight ?? 0,
            completed: false,
          );
        }).toList();

        return ExerciseLog(
          id: exerciseLogId,
          exerciseId: exercise.id,
          exerciseName: exercise.name,
          setLogs: setLogs,
        );
      }).toList();

      final session = Session(
        id: sessionId,
        programId: event.program.id,
        programName: event.program.name,
        startedAt: DateTime.now(),
        exerciseLogs: exerciseLogs,
      );

      await _sessionRepository.create(session);

      // Expand first exercise by default
      final expandedIds = exerciseLogs.isNotEmpty
          ? {exerciseLogs.first.id}
          : <String>{};

      emit(
        SessionActive(
          session: session,
          elapsedSeconds: 0,
          expandedExerciseIds: expandedIds,
        ),
      );

      _startTimer();
    } catch (e) {
      emit(SessionError('Failed to start session: ${e.toString()}'));
    }
  }

  Future<void> _onLoadSession(
    LoadSession event,
    Emitter<SessionState> emit,
  ) async {
    emit(const SessionLoading());

    try {
      final session = await _sessionRepository.getById(event.sessionId);
      if (session == null) {
        emit(const SessionError('Session not found'));
        return;
      }

      if (session.isCompleted) {
        emit(SessionCompleted(session));
      } else {
        final elapsed = DateTime.now().difference(session.startedAt).inSeconds;
        emit(
          SessionActive(
            session: session,
            elapsedSeconds: elapsed,
            expandedExerciseIds: {},
          ),
        );
        _startTimer();
      }
    } catch (e) {
      emit(SessionError('Failed to load session: ${e.toString()}'));
    }
  }

  void _onTickTimer(TickTimer event, Emitter<SessionState> emit) {
    final currentState = state;
    if (currentState is SessionActive) {
      final elapsed = DateTime.now()
          .difference(currentState.session.startedAt)
          .inSeconds;
      emit(currentState.copyWith(elapsedSeconds: elapsed));
    }
  }

  Future<void> _onUpdateSetLog(
    UpdateSetLog event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    try {
      final updatedExerciseLogs = currentState.session.exerciseLogs.map((log) {
        if (log.id == event.exerciseLogId) {
          final updatedSetLogs = log.setLogs.map((setLog) {
            if (setLog.setNumber == event.setLog.setNumber) {
              return event.setLog;
            }
            return setLog;
          }).toList();
          return log.copyWith(setLogs: updatedSetLogs);
        }
        return log;
      }).toList();

      final updatedSession = currentState.session.copyWith(
        exerciseLogs: updatedExerciseLogs,
      );

      // Check if all sets for this exercise are complete
      final exerciseLog = updatedExerciseLogs.firstWhere(
        (l) => l.id == event.exerciseLogId,
      );
      final allComplete = exerciseLog.setLogs.every((s) => s.completed);

      var expandedIds = Set<String>.from(currentState.expandedExerciseIds);
      if (allComplete) {
        expandedIds.remove(event.exerciseLogId);
      }

      emit(
        currentState.copyWith(
          session: updatedSession,
          expandedExerciseIds: expandedIds,
        ),
      );

      // Persist to database
      await _sessionRepository.saveSetLog(
        event.exerciseLogId,
        exerciseLog,
        event.setLog,
      );
    } catch (e) {
      // Silent fail for UI updates
    }
  }

  Future<void> _onCompleteSet(
    CompleteSet event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    try {
      final updatedExerciseLogs = currentState.session.exerciseLogs.map((log) {
        if (log.id == event.exerciseLogId) {
          final updatedSetLogs = log.setLogs.map((setLog) {
            if (setLog.setNumber == event.setNumber) {
              return setLog.copyWith(
                actualReps: event.actualReps,
                actualWeight: event.actualWeight,
                completed: true,
              );
            }
            return setLog;
          }).toList();
          return log.copyWith(setLogs: updatedSetLogs);
        }
        return log;
      }).toList();

      final updatedSession = currentState.session.copyWith(
        exerciseLogs: updatedExerciseLogs,
      );

      // Find the completed set log
      final exerciseLog = updatedExerciseLogs.firstWhere(
        (l) => l.id == event.exerciseLogId,
      );
      final completedSet = exerciseLog.setLogs.firstWhere(
        (s) => s.setNumber == event.setNumber,
      );

      // Check if all sets for this exercise are complete
      final allComplete = exerciseLog.setLogs.every((s) => s.completed);

      var expandedIds = Set<String>.from(currentState.expandedExerciseIds);
      if (allComplete) {
        expandedIds.remove(event.exerciseLogId);
        // Auto-expand next incomplete exercise
        final nextIncomplete = updatedExerciseLogs
            .where((l) => !l.setLogs.every((s) => s.completed))
            .firstOrNull;
        if (nextIncomplete != null) {
          expandedIds.add(nextIncomplete.id);
        }
      }

      emit(
        currentState.copyWith(
          session: updatedSession,
          expandedExerciseIds: expandedIds,
        ),
      );

      // Persist immediately
      await _sessionRepository.saveSetLog(
        event.exerciseLogId,
        exerciseLog,
        completedSet,
      );
    } catch (e) {
      // Silent fail
    }
  }

  void _onExpandExercise(ExpandExercise event, Emitter<SessionState> emit) {
    final currentState = state;
    if (currentState is SessionActive) {
      final expandedIds = Set<String>.from(currentState.expandedExerciseIds)
        ..add(event.exerciseLogId);
      emit(currentState.copyWith(expandedExerciseIds: expandedIds));
    }
  }

  void _onCollapseExercise(CollapseExercise event, Emitter<SessionState> emit) {
    final currentState = state;
    if (currentState is SessionActive) {
      final expandedIds = Set<String>.from(currentState.expandedExerciseIds)
        ..remove(event.exerciseLogId);
      emit(currentState.copyWith(expandedExerciseIds: expandedIds));
    }
  }

  Future<void> _onFinishSession(
    FinishSession event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    _stopTimer();

    try {
      final completedAt = DateTime.now();
      await _sessionRepository.completeSession(
        currentState.session.id,
        completedAt,
      );

      // Prevent emitting SessionCompleted if state changed (e.g. ResetSession called)
      if (state is! SessionActive) return;

      final completedSession = currentState.session.copyWith(
        completedAt: completedAt,
      );

      emit(SessionCompleted(completedSession));
    } catch (e) {
      emit(SessionError('Failed to finish session: ${e.toString()}'));
    }
  }

  void _onResetSession(ResetSession event, Emitter<SessionState> emit) {
    _stopTimer();
    emit(const SessionInitial());
  }

  void _onAbortSession(AbortSession event, Emitter<SessionState> emit) {
    _stopTimer();
    emit(const SessionInitial());
  }

  void _onAddSet(AddSet event, Emitter<SessionState> emit) {
    final currentState = state;
    if (currentState is! SessionActive) return;

    final updatedExerciseLogs = currentState.session.exerciseLogs.map((log) {
      if (log.id == event.exerciseLogId) {
        final newSetNumber = log.setLogs.length + 1;
        final lastSet = log.setLogs.isNotEmpty ? log.setLogs.last : null;
        final newSetLog = SetLog(
          id: _uuid.v4(),
          setNumber: newSetNumber,
          targetReps: lastSet?.targetReps ?? 10,
          actualReps: lastSet?.actualReps ?? 10,
          targetWeight: lastSet?.targetWeight ?? 0.0,
          actualWeight: lastSet?.actualWeight ?? 0.0,
          completed: false,
        );
        return log.copyWith(setLogs: [...log.setLogs, newSetLog]);
      }
      return log;
    }).toList();

    emit(
      currentState.copyWith(
        session: currentState.session.copyWith(
          exerciseLogs: updatedExerciseLogs,
        ),
      ),
    );
  }

  void _onRemoveSet(RemoveSet event, Emitter<SessionState> emit) {
    final currentState = state;
    if (currentState is! SessionActive) return;

    final updatedExerciseLogs = currentState.session.exerciseLogs.map((log) {
      if (log.id == event.exerciseLogId) {
        if (log.setLogs.length <= 1) return log; // Keep at least 1 set
        final updatedSetLogs = log.setLogs
            .where((s) => s.setNumber != event.setNumber)
            .toList();
        // Renumber sets
        for (int i = 0; i < updatedSetLogs.length; i++) {
          updatedSetLogs[i] = updatedSetLogs[i].copyWith(setNumber: i + 1);
        }
        return log.copyWith(setLogs: updatedSetLogs);
      }
      return log;
    }).toList();

    emit(
      currentState.copyWith(
        session: currentState.session.copyWith(
          exerciseLogs: updatedExerciseLogs,
        ),
      ),
    );
  }

  @override
  Future<void> close() {
    _stopTimer();
    return super.close();
  }
}
