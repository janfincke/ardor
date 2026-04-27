import 'dart:async';
import 'dart:developer' show log;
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
    on<FinishSession>(_onFinishSession);
    on<ResetSession>(_onResetSession);
    on<AbortSession>(_onAbortSession);
    on<AddSet>(_onAddSet);
    on<RemoveSet>(_onRemoveSet);
    on<UndoCompleteSet>(_onUndoCompleteSet);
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

      emit(SessionActive(session: session, elapsedSeconds: 0));

      _startTimer();
    } catch (e, stackTrace) {
      log(
        'Failed to start session: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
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
        emit(SessionActive(session: session, elapsedSeconds: elapsed));
        _startTimer();
      }
    } catch (e, stackTrace) {
      log(
        'Failed to load session: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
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

      final exerciseLog = updatedExerciseLogs.firstWhere(
        (l) => l.id == event.exerciseLogId,
      );

      emit(currentState.copyWith(session: updatedSession));

      // Persist to database
      await _sessionRepository.saveSetLog(
        currentState.session.id,
        exerciseLog,
        event.setLog,
      );
    } catch (e, stackTrace) {
      log(
        'UpdateSetLog failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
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

      emit(currentState.copyWith(session: updatedSession));

      // Persist immediately
      await _sessionRepository.saveSetLog(
        currentState.session.id,
        exerciseLog,
        completedSet,
      );
    } catch (e, stackTrace) {
      log(
        'CompleteSet failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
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
    } catch (e, stackTrace) {
      log(
        'FinishSession failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
      emit(SessionError('Failed to finish session: ${e.toString()}'));
    }
  }

  void _onResetSession(ResetSession event, Emitter<SessionState> emit) {
    _stopTimer();
    emit(const SessionInitial());
  }

  Future<void> _onAbortSession(
    AbortSession event,
    Emitter<SessionState> emit,
  ) async {
    _stopTimer();
    final currentState = state;
    if (currentState is SessionActive) {
      try {
        await _sessionRepository.delete(currentState.session.id);
      } catch (e, stackTrace) {
        log(
          'AbortSession delete failed: $e',
          name: 'SessionBloc',
          stackTrace: stackTrace,
        );
      }
    }
    emit(const SessionInitial());
  }

  Future<void> _onAddSet(AddSet event, Emitter<SessionState> emit) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    ExerciseLog? targetLog;
    SetLog? newSetLog;

    final updatedExerciseLogs = currentState.session.exerciseLogs.map((log) {
      if (log.id == event.exerciseLogId) {
        final newSetNumber = log.setLogs.length + 1;
        final lastSet = log.setLogs.isNotEmpty ? log.setLogs.last : null;
        newSetLog = SetLog(
          id: _uuid.v4(),
          setNumber: newSetNumber,
          targetReps: lastSet?.targetReps ?? 10,
          actualReps: lastSet?.actualReps ?? 10,
          targetWeight: lastSet?.targetWeight ?? 0.0,
          actualWeight: lastSet?.actualWeight ?? 0.0,
          completed: false,
        );
        final updatedLog = log.copyWith(setLogs: [...log.setLogs, newSetLog!]);
        targetLog = updatedLog;
        return updatedLog;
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

    if (targetLog != null && newSetLog != null) {
      try {
        await _sessionRepository.saveSetLog(
          currentState.session.id,
          targetLog!,
          newSetLog!,
        );
      } catch (e, stackTrace) {
        log('AddSet failed: $e', name: 'SessionBloc', stackTrace: stackTrace);
      }
    }
  }

  Future<void> _onRemoveSet(RemoveSet event, Emitter<SessionState> emit) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    String? removedSetLogId;
    ExerciseLog? updatedExerciseLog;

    final updatedExerciseLogs = currentState.session.exerciseLogs.map((log) {
      if (log.id == event.exerciseLogId) {
        if (log.setLogs.length <= 1) return log; // Keep at least 1 set
        final removed = log.setLogs.firstWhere(
          (s) => s.setNumber == event.setNumber,
          orElse: () => log.setLogs.last,
        );
        removedSetLogId = removed.id;
        final updatedSetLogs = log.setLogs
            .where((s) => s.setNumber != event.setNumber)
            .toList();
        // Renumber sets
        for (int i = 0; i < updatedSetLogs.length; i++) {
          updatedSetLogs[i] = updatedSetLogs[i].copyWith(setNumber: i + 1);
        }
        updatedExerciseLog = log.copyWith(setLogs: updatedSetLogs);
        return updatedExerciseLog!;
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

    if (removedSetLogId != null) {
      try {
        await _sessionRepository.deleteSetLog(removedSetLogId!);
        // Persist renumbered set_numbers so DB stays in sync
        final exerciseLog = updatedExerciseLog;
        if (exerciseLog != null) {
          for (final setLog in exerciseLog.setLogs) {
            await _sessionRepository.saveSetLog(
              currentState.session.id,
              exerciseLog,
              setLog,
            );
          }
        }
      } catch (e, stackTrace) {
        log(
          'RemoveSet failed: $e',
          name: 'SessionBloc',
          stackTrace: stackTrace,
        );
      }
    }
  }

  Future<void> _onUndoCompleteSet(
    UndoCompleteSet event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    try {
      final updatedExerciseLogs = currentState.session.exerciseLogs.map((log) {
        if (log.id == event.exerciseLogId) {
          final updatedSetLogs = log.setLogs.map((setLog) {
            if (setLog.setNumber == event.setNumber) {
              return setLog.copyWith(completed: false);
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

      final exerciseLog = updatedExerciseLogs.firstWhere(
        (l) => l.id == event.exerciseLogId,
      );
      final undoSet = exerciseLog.setLogs.firstWhere(
        (s) => s.setNumber == event.setNumber,
      );

      emit(currentState.copyWith(session: updatedSession));

      await _sessionRepository.saveSetLog(
        currentState.session.id,
        exerciseLog,
        undoSet,
      );
    } catch (e, stackTrace) {
      log(
        'UndoCompleteSet failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> close() {
    _stopTimer();
    return super.close();
  }
}
