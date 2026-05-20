import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart' as gr;
import 'constants/strings.dart';
import 'blocs/blocs.dart';
import 'repositories/repositories.dart';
import 'router.dart';
import 'theme.dart';
import 'services/services.dart';
import 'utils/session_utils.dart';
import 'widgets/widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notificationService = NotificationService();
  try {
    await notificationService.init();
  } catch (_) {
    // Notification channel init failed (e.g. missing icon resource).
    // App runs without notification support.
  }
  String? inProgressSessionId;
  try {
    final session = await SqliteSessionStore().getInProgress(
      maxAge: const Duration(hours: 24),
    );
    inProgressSessionId = session?.id;
  } catch (_) {
    // Start normally if restore fails
  }
  try {
    await SettingsRepository.instance.load();
  } catch (_) {
    // Run with defaults if settings load fails
  }
  runApp(
    GymTrackerApp(
      inProgressSessionId: inProgressSessionId,
      notificationService: notificationService,
    ),
  );
}

class GymTrackerApp extends StatefulWidget {
  final String? inProgressSessionId;
  final NotificationService? notificationService;
  // Injectable for testing; production always uses null (bloc created internally).
  final SessionBloc? sessionBloc;

  const GymTrackerApp({
    super.key,
    this.inProgressSessionId,
    this.notificationService,
    this.sessionBloc,
  });

  @override
  State<GymTrackerApp> createState() => _GymTrackerAppState();
}

class _GymTrackerAppState extends State<GymTrackerApp> {
  late final gr.GoRouter _router;
  late final ThemeBloc _themeBloc;
  late final NotificationService _notificationService;
  bool _sessionNotificationActive = false;
  bool _wasRestOver = false;
  bool _overlayFinishOpen = false;
  bool _overlayAbandonOpen = false;

  StreamSubscription<NotificationTap>? _tapSubscription;

  @override
  void initState() {
    super.initState();
    _router = createRouter();
    _themeBloc = ThemeBloc()..add(const LoadTheme());
    assert(
      widget.notificationService != null,
      'notificationService is required',
    );
    _notificationService = widget.notificationService!;
    _tapSubscription = _notificationService.taps.listen((_) {
      final location =
          _router.routerDelegate.currentConfiguration.last.matchedLocation;
      if (!location.startsWith('/session')) {
        _router.push('/session');
      }
    });
  }

  @override
  void dispose() {
    _tapSubscription?.cancel();
    _notificationService.dispose();
    _themeBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _themeBloc),
        BlocProvider(create: (_) => ProgramBloc()..add(const LoadPrograms())),
        if (widget.sessionBloc != null)
          BlocProvider<SessionBloc>.value(value: widget.sessionBloc!)
        else
          BlocProvider(
            create: (_) {
              final sessionBloc = SessionBloc();
              final id = widget.inProgressSessionId;
              if (id != null) {
                sessionBloc.add(LoadSession(id));
              }
              return sessionBloc;
            },
          ),
      ],
      child: BlocListener<SessionBloc, SessionState>(
        listener: (context, state) {
          if (state is SessionActive) {
            if (!_sessionNotificationActive) {
              _sessionNotificationActive = true;
              _notificationService.showSessionNotification();
            }
            final isRestOver = state.isRestOver;
            if (!_wasRestOver && isRestOver) {
              _notificationService.showRestTimerExpiredNotification();
            }
            _wasRestOver = isRestOver;
          } else {
            if (_sessionNotificationActive) {
              _sessionNotificationActive = false;
              _notificationService.dismissSessionNotification();
            }
            if (_wasRestOver) {
              _wasRestOver = false;
              _notificationService.dismissRestTimerExpiredNotification();
            }
          }
        },
        child: BlocBuilder<ThemeBloc, ThemeState>(
          builder: (context, themeState) {
            return BlocBuilder<SessionBloc, SessionState>(
              builder: (context, sessionState) {
                final activeSession = sessionState is SessionActive
                    ? sessionState
                    : null;

                return Stack(
                  alignment: Alignment.topLeft,
                  children: [
                    MaterialApp.router(
                      title: Strings.appName,
                      theme: AppTheme.light,
                      darkTheme: AppTheme.dark,
                      themeMode: themeState.mode,
                      routerConfig: _router,
                      debugShowCheckedModeBanner: false,
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: activeSession != null
                            ? ListenableBuilder(
                                key: const ValueKey('overlay'),
                                listenable: _router.routerDelegate,
                                builder: (context, _) {
                                  final currentPath = _router
                                      .routerDelegate
                                      .currentConfiguration
                                      .last
                                      .matchedLocation;
                                  final showOverlay = !currentPath.startsWith(
                                    '/session',
                                  );

                                  if (!showOverlay) {
                                    return const SizedBox.shrink();
                                  }

                                  return BlocBuilder<SessionBloc, SessionState>(
                                    builder: (context, liveState) {
                                      final liveSession =
                                          liveState is SessionActive
                                          ? liveState
                                          : activeSession;
                                      return SessionStatusBar(
                                        sessionState: liveSession,
                                        onTap: () {
                                          _router.push('/session');
                                        },
                                        onFinish: () async {
                                          if (_overlayFinishOpen) return;
                                          _overlayFinishOpen = true;
                                          try {
                                            final captured = liveSession;
                                            final bloc = context
                                                .read<SessionBloc>();
                                            if (!hasUnfinishedSets(captured)) {
                                              bloc.add(const FinishSession());
                                              final finalState = await bloc
                                                  .stream
                                                  .firstWhere(
                                                    (s) =>
                                                        s is SessionCompleted ||
                                                        s is SessionInitial ||
                                                        s is SessionError,
                                                  );
                                              if (finalState
                                                      is SessionCompleted &&
                                                  context.mounted) {
                                                _router.push(
                                                  '/session/summary/${finalState.session.id}',
                                                );
                                              }
                                              return;
                                            }

                                            final dialogContext =
                                                rootNavigatorKey.currentContext;
                                            if (dialogContext == null) return;

                                            final count = unfinishedSetCount(
                                              captured,
                                            );
                                            final shouldFinish = await showDialog<bool>(
                                              context: dialogContext,
                                              builder: (context) => AlertDialog(
                                                title: const Text(
                                                  Strings.finishSessionTitle,
                                                ),
                                                content: Text(
                                                  'You have $count unfinished set${count == 1 ? '' : 's'}. Finish anyway?',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.of(
                                                          context,
                                                        ).pop(false),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.of(
                                                          context,
                                                        ).pop(true),
                                                    child: const Text('Finish'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (shouldFinish == true &&
                                                context.mounted) {
                                              bloc.add(const FinishSession());
                                              final finalState = await bloc
                                                  .stream
                                                  .firstWhere(
                                                    (s) =>
                                                        s is SessionCompleted ||
                                                        s is SessionInitial ||
                                                        s is SessionError,
                                                  );
                                              if (finalState
                                                      is SessionCompleted &&
                                                  context.mounted) {
                                                _router.push(
                                                  '/session/summary/${finalState.session.id}',
                                                );
                                              }
                                            }
                                          } finally {
                                            _overlayFinishOpen = false;
                                          }
                                        },
                                        onAbandon: () async {
                                          if (_overlayAbandonOpen) return;
                                          _overlayAbandonOpen = true;
                                          try {
                                            final dialogContext =
                                                rootNavigatorKey.currentContext;
                                            if (dialogContext == null) return;

                                            final shouldAbandon =
                                                await showDialog<bool>(
                                                  context: dialogContext,
                                                  builder: (context) => AlertDialog(
                                                    title: const Text(
                                                      Strings
                                                          .abandonSessionTitle,
                                                    ),
                                                    content: const Text(
                                                      Strings
                                                          .abandonSessionBody,
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.of(
                                                              context,
                                                            ).pop(false),
                                                        child: const Text(
                                                          'Go Back',
                                                        ),
                                                      ),
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.of(
                                                              context,
                                                            ).pop(true),
                                                        style:
                                                            TextButton.styleFrom(
                                                              foregroundColor:
                                                                  Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .error,
                                                            ),
                                                        child: const Text(
                                                          'Abandon',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                            if (shouldAbandon == true &&
                                                context.mounted) {
                                              context.read<SessionBloc>().add(
                                                const AbortSession(),
                                              );
                                              _router.go('/');
                                            }
                                          } finally {
                                            _overlayAbandonOpen = false;
                                          }
                                        },
                                      );
                                    },
                                  );
                                },
                              )
                            : const SizedBox.shrink(key: ValueKey('empty')),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
