import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../repositories/repositories.dart';
import 'session_bloc.dart';
import 'session_event.dart';
import 'session_overlay_event.dart';
import 'session_overlay_state.dart';
import 'session_state.dart';

class SessionOverlayBloc
    extends Bloc<SessionOverlayEvent, SessionOverlayState> {
  final SessionBloc _sessionBloc;
  final SessionStore _sessionStore;
  final GoRouter _router;
  StreamSubscription<SessionState>? _sessionSubscription;

  SessionOverlayBloc({
    required SessionBloc sessionBloc,
    required SessionStore sessionStore,
    required GoRouter router,
  }) : _sessionBloc = sessionBloc,
       _sessionStore = sessionStore,
       _router = router,
       super(const OverlayHidden()) {
    on<RouteChanged>(_onRouteChanged);
    on<FinishRequested>(_onFinishRequested);
    on<AbandonRequested>(_onAbandonRequested);
    on<RetryFinish>(_onRetryFinish);
    on<_SessionStateEnded>(_onSessionStateEnded);
    on<_SessionStateUpdated>(_onSessionStateUpdated);

    _sessionSubscription = _sessionBloc.stream.listen(_onSessionStateChanged);
  }

  void _onSessionStateChanged(SessionState sessionState) {
    if (sessionState is SessionActive && state is OverlayVisible) {
      add(_SessionStateUpdated(sessionState));
    } else if (sessionState is! SessionActive && state is OverlayVisible) {
      add(_SessionStateEnded());
    }
  }

  void _onSessionStateUpdated(
    _SessionStateUpdated event,
    Emitter<SessionOverlayState> emit,
  ) {
    emit(OverlayVisible(event.session));
  }

  void _onSessionStateEnded(
    _SessionStateEnded event,
    Emitter<SessionOverlayState> emit,
  ) {
    emit(const OverlayHidden());
  }

  void _onRouteChanged(RouteChanged event, Emitter<SessionOverlayState> emit) {
    final sessionState = _sessionBloc.state;
    if (sessionState is SessionActive) {
      if (event.path.startsWith('/session')) {
        emit(const OverlayHidden());
      } else {
        emit(OverlayVisible(sessionState));
      }
    } else {
      emit(const OverlayHidden());
    }
  }

  Future<void> _onFinishRequested(
    FinishRequested event,
    Emitter<SessionOverlayState> emit,
  ) async {
    final currentState = _sessionBloc.state;
    if (currentState is! SessionActive) return;
    final capturedSession = currentState.session;

    _sessionBloc.add(const FinishSession());

    try {
      final result = await _sessionBloc.stream.firstWhere(
        (s) =>
            s is SessionCompleted || s is SessionInitial || s is SessionError,
      );

      if (result is SessionCompleted) {
        _router.push('/session/summary/${result.session.id}');
        emit(const OverlayHidden());
      } else if (result is SessionError) {
        emit(
          OverlayError(
            'Failed to finish session: ${result.message}',
            session: capturedSession,
          ),
        );
      } else {
        // SessionInitial — session was reset
        emit(const OverlayHidden());
      }
    } catch (_) {
      emit(
        OverlayError('An unexpected error occurred', session: capturedSession),
      );
    }
  }

  Future<void> _onAbandonRequested(
    AbandonRequested event,
    Emitter<SessionOverlayState> emit,
  ) async {
    final currentState = _sessionBloc.state;
    if (currentState is! SessionActive) return;

    _sessionBloc.add(const AbortSession());
    _router.go('/');
    emit(const OverlayHidden());
  }

  Future<void> _onRetryFinish(
    RetryFinish event,
    Emitter<SessionOverlayState> emit,
  ) async {
    final currentState = state;
    if (currentState is! OverlayError || currentState.session == null) return;

    final session = currentState.session!;
    final completedSession = session.copyWith(completedAt: DateTime.now());

    try {
      await _sessionStore.save(completedSession);
      _sessionBloc.add(const ResetSession());
      _router.push('/session/summary/${completedSession.id}');
      emit(const OverlayHidden());
    } catch (e) {
      emit(OverlayError('Failed to finish session: $e', session: session));
    }
  }

  @override
  Future<void> close() {
    _sessionSubscription?.cancel();
    return super.close();
  }
}

/// Internal event raised when [SessionBloc] transitions away from
/// [SessionActive] (e.g. after an abandon from the active-session
/// screen completes asynchronously).
class _SessionStateEnded extends SessionOverlayEvent {
  const _SessionStateEnded();
}

/// Internal event raised when [SessionBloc] emits an updated [SessionActive]
/// state (e.g. every tick of the elapsed timer) so the overlay stays in sync.
class _SessionStateUpdated extends SessionOverlayEvent {
  final SessionActive session;

  const _SessionStateUpdated(this.session);

  @override
  List<Object?> get props => [session];
}
