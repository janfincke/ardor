import 'dart:developer' show log;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../models/models.dart';
import '../../repositories/repositories.dart';
import 'flutter_timer.dart';
import 'session_engine.dart';
import 'session_event.dart';
import 'session_factory.dart';
import 'session_state.dart';
import 'timer_port.dart';

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  final SessionStore _sessionStore;
  final SessionEngine _sessionEngine;
  final SessionFactory _sessionFactory;
  final TimerPort _timerPort;
  final Uuid _uuid = const Uuid();

  SessionBloc({
    SessionStore? sessionStore,
    SessionEngine? sessionEngine,
    SessionFactory? sessionFactory,
    TimerPort? timerPort,
  }) : _sessionStore = sessionStore ?? SqliteSessionStore(),
       _sessionEngine = sessionEngine ?? const SessionEngine(),
       _sessionFactory = sessionFactory ?? const SessionFactory(),
       _timerPort = timerPort ?? FlutterTimer(),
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
    on<SkipRest>(_onSkipRest);
    on<AdjustRestDuration>(_onAdjustRestDuration);
  }

  Future<void> _onStartSession(
    StartSession event,
    Emitter<SessionState> emit,
  ) async {
    emit(const SessionLoading());

    try {
      final sessionId = _uuid.v4();
      // Snapshot the current default once so this Session is isolated from
      // later Settings changes.
      final defaultRestDurationSeconds =
          SettingsRepository.instance.defaultRestDurationSeconds;
      final session = _sessionFactory.createFromProgram(
        program: event.program,
        sessionId: sessionId,
        generateId: () => _uuid.v4(),
        defaultRestDurationSeconds: defaultRestDurationSeconds,
      );

      await _sessionStore.save(session);

      emit(SessionActive(session: session, elapsedSeconds: 0));

      _timerPort.start(() => add(const TickTimer()));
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
      final session = await _sessionStore.load(event.sessionId);
      if (session == null) {
        emit(const SessionError('Session not found'));
        return;
      }

      if (session.isCompleted) {
        emit(SessionCompleted(session));
      } else {
        final elapsed = DateTime.now().difference(session.startedAt).inSeconds;
        emit(SessionActive(session: session, elapsedSeconds: elapsed));
        _timerPort.start(() => add(const TickTimer()));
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

    final updatedSession = _sessionEngine.updateSetLog(
      currentState.session,
      event.exerciseLogId,
      event.setLog,
    );

    try {
      await _sessionStore.save(updatedSession);
      emit(currentState.copyWith(session: updatedSession));
    } catch (e, stackTrace) {
      log(
        'UpdateSetLog failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
      emit(SessionError('Failed to update set: ${e.toString()}'));
    }
  }

  Future<void> _onCompleteSet(
    CompleteSet event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    final targetLog = currentState.session.exerciseLogs.firstWhere(
      (l) => l.id == event.exerciseLogId,
    );
    // Always reset to the exercise default for the next rest period.
    // AdjustRestDuration only affects the currently active rest timer.
    final restDuration = targetLog.restDurationSeconds;

    final updatedSession = _sessionEngine.completeSet(
      currentState.session,
      event.exerciseLogId,
      event.setNumber,
      actualReps: event.actualReps,
      actualWeight: event.actualWeight,
      restDurationSeconds: restDuration,
    );

    try {
      await _sessionStore.save(updatedSession);
      emit(currentState.copyWith(session: updatedSession));
    } catch (e, stackTrace) {
      log(
        'CompleteSet failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
      emit(SessionError('Failed to complete set: ${e.toString()}'));
    }
  }

  Future<void> _onFinishSession(
    FinishSession event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    _timerPort.stop();

    try {
      final completedAt = DateTime.now();
      final completedSession = currentState.session.copyWith(
        completedAt: completedAt,
      );

      await _sessionStore.save(completedSession);

      if (state is! SessionActive) return;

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
    _timerPort.stop();
    emit(const SessionInitial());
  }

  Future<void> _onAbortSession(
    AbortSession event,
    Emitter<SessionState> emit,
  ) async {
    _timerPort.stop();
    final currentState = state;
    if (currentState is SessionActive) {
      try {
        await _sessionStore.delete(currentState.session.id);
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

    final targetLog = currentState.session.exerciseLogs.firstWhere(
      (l) => l.id == event.exerciseLogId,
    );
    final lastSet = targetLog.setLogs.isNotEmpty
        ? targetLog.setLogs.last
        : null;
    final newSetLog = SetLog(
      id: _uuid.v4(),
      setNumber: targetLog.setLogs.length + 1,
      targetReps: lastSet?.targetReps ?? 10,
      actualReps: lastSet?.actualReps ?? 10,
      targetWeight: lastSet?.targetWeight ?? 0.0,
      actualWeight: lastSet?.actualWeight ?? 0.0,
      completed: false,
    );

    final updatedSession = _sessionEngine.addSet(
      currentState.session,
      event.exerciseLogId,
      newSetLog,
    );

    try {
      await _sessionStore.save(updatedSession);
      emit(currentState.copyWith(session: updatedSession));
    } catch (e, stackTrace) {
      log('AddSet failed: $e', name: 'SessionBloc', stackTrace: stackTrace);
      emit(SessionError('Failed to add set: ${e.toString()}'));
    }
  }

  Future<void> _onRemoveSet(RemoveSet event, Emitter<SessionState> emit) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    final updatedSession = _sessionEngine.removeSet(
      currentState.session,
      event.exerciseLogId,
      event.setNumber,
    );

    try {
      await _sessionStore.save(updatedSession);
      emit(currentState.copyWith(session: updatedSession));
    } catch (e, stackTrace) {
      log('RemoveSet failed: $e', name: 'SessionBloc', stackTrace: stackTrace);
      emit(SessionError('Failed to remove set: ${e.toString()}'));
    }
  }

  Future<void> _onUndoCompleteSet(
    UndoCompleteSet event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    final updatedSession = _sessionEngine.undoCompleteSet(
      currentState.session,
      event.exerciseLogId,
      event.setNumber,
    );

    try {
      await _sessionStore.save(updatedSession);
      emit(currentState.copyWith(session: updatedSession));
    } catch (e, stackTrace) {
      log(
        'UndoCompleteSet failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
      emit(SessionError('Failed to undo set completion: ${e.toString()}'));
    }
  }

  Future<void> _onSkipRest(SkipRest event, Emitter<SessionState> emit) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    final updatedSession = _sessionEngine.skipRest(currentState.session);

    try {
      await _sessionStore.save(updatedSession);
      emit(currentState.copyWith(session: updatedSession));
    } catch (e, stackTrace) {
      log('SkipRest failed: $e', name: 'SessionBloc', stackTrace: stackTrace);
      emit(SessionError('Failed to skip rest: ${e.toString()}'));
    }
  }

  Future<void> _onAdjustRestDuration(
    AdjustRestDuration event,
    Emitter<SessionState> emit,
  ) async {
    final currentState = state;
    if (currentState is! SessionActive) return;

    final updatedSession = _sessionEngine.adjustRestDuration(
      currentState.session,
      event.seconds,
    );

    try {
      await _sessionStore.save(updatedSession);
      emit(currentState.copyWith(session: updatedSession));
    } catch (e, stackTrace) {
      log(
        'AdjustRestDuration failed: $e',
        name: 'SessionBloc',
        stackTrace: stackTrace,
      );
      emit(SessionError('Failed to adjust rest: ${e.toString()}'));
    }
  }

  @override
  Future<void> close() {
    _timerPort.stop();
    return super.close();
  }
}
