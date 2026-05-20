import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/repositories.dart';
import 'history_event.dart';
import 'history_state.dart';

class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  final SessionStore _sessionStore;

  HistoryBloc({SessionStore? sessionStore})
    : _sessionStore = sessionStore ?? SqliteSessionStore(),
      super(const HistoryInitial()) {
    on<LoadHistory>(_onLoadHistory);
    on<RefreshHistory>(_onRefreshHistory);
    on<DeleteHistorySession>(_onDeleteHistorySession);
  }

  Future<void> _onLoadHistory(
    LoadHistory event,
    Emitter<HistoryState> emit,
  ) async {
    emit(const HistoryLoading());

    try {
      final sessions = await _sessionStore.getCompleted();
      emit(HistoryLoaded(sessions));
    } catch (e) {
      emit(HistoryError('Failed to load history: ${e.toString()}'));
    }
  }

  Future<void> _onRefreshHistory(
    RefreshHistory event,
    Emitter<HistoryState> emit,
  ) async {
    try {
      final sessions = await _sessionStore.getCompleted();
      emit(HistoryLoaded(sessions));
    } catch (e) {
      emit(HistoryError('Failed to refresh history: ${e.toString()}'));
    }
  }

  Future<void> _onDeleteHistorySession(
    DeleteHistorySession event,
    Emitter<HistoryState> emit,
  ) async {
    try {
      await _sessionStore.delete(event.sessionId);
      final sessions = await _sessionStore.getCompleted();
      emit(HistoryLoaded(sessions));
    } catch (e) {
      emit(HistoryError('Failed to delete session: ${e.toString()}'));
    }
  }
}
