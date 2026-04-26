import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'screens/screens.dart';
import 'blocs/blocs.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter([String initialLocation = '/']) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/program/new',
        name: 'program-new',
        builder: (context, state) => const ProgramEditorScreen(),
      ),
      GoRoute(
        path: '/program/edit/:id',
        name: 'program-edit',
        builder: (context, state) {
          final programId = state.pathParameters['id']!;
          return ProgramEditorScreen(programId: programId);
        },
      ),
      GoRoute(
        path: '/program/:id',
        name: 'program-detail',
        builder: (context, state) {
          final programId = state.pathParameters['id']!;
          return ProgramDetailScreen(programId: programId);
        },
      ),
      GoRoute(
        path: '/session/summary/:sessionId',
        name: 'session-summary',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          return SessionSummaryScreen(sessionId: sessionId);
        },
      ),
      GoRoute(
        path: '/session',
        name: 'session',
        builder: (context, state) {
          final programId = state.uri.queryParameters['programId'];
          final sessionId = state.uri.queryParameters['sessionId'];
          return ActiveSessionScreen(
            programId: programId,
            sessionId: sessionId,
          );
        },
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/history',
        name: 'history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/history/:sessionId',
        name: 'history-detail',
        builder: (context, state) {
          final sessionId = state.pathParameters['sessionId']!;
          final historyBloc = state.extra as HistoryBloc?;
          return HistoryDetailScreen(
            sessionId: sessionId,
            historyBloc: historyBloc,
          );
        },
      ),
    ],
  );
}
