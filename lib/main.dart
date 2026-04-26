import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart' as gr;
import 'blocs/blocs.dart';
import 'router.dart';
import 'theme.dart';
import 'widgets/widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Don't auto-restore sessions - user resumes from history if needed
  runApp(const GymTrackerApp());
}

class GymTrackerApp extends StatefulWidget {
  const GymTrackerApp({super.key});

  @override
  State<GymTrackerApp> createState() => _GymTrackerAppState();
}

class _GymTrackerAppState extends State<GymTrackerApp> {
  late final gr.GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createRouter();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ProgramBloc()..add(const LoadPrograms())),
        BlocProvider(create: (_) => SessionBloc()),
      ],
      child: BlocBuilder<SessionBloc, SessionState>(
        builder: (context, sessionState) {
          final activeSession = sessionState is SessionActive
              ? sessionState
              : null;

          return Stack(
            alignment: Alignment.topLeft,
            children: [
              MaterialApp.router(
                title: 'Gym Tracker',
                theme: AppTheme.light,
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

                            if (!showOverlay) return const SizedBox.shrink();

                            return SessionStatusBar(
                              sessionState: activeSession,
                              onTap: () {
                                _router.push('/session');
                              },
                              onFinish: () {
                                context.read<SessionBloc>().add(
                                  const FinishSession(),
                                );
                                _router.push(
                                  '/session/summary/${activeSession.session.id}',
                                );
                              },
                              onAbandon: () async {
                                final dialogContext =
                                    rootNavigatorKey.currentContext;
                                if (dialogContext == null) return;

                                final shouldAbandon = await showDialog<bool>(
                                  context: dialogContext,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Abandon Workout?'),
                                    content: const Text(
                                      'Your progress will be lost.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(false),
                                        child: const Text('Go Back'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(true),
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.red,
                                        ),
                                        child: const Text('Abandon'),
                                      ),
                                    ],
                                  ),
                                );
                                if (shouldAbandon == true && context.mounted) {
                                  context.read<SessionBloc>().add(
                                    const AbortSession(),
                                  );
                                  _router.go('/');
                                }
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
      ),
    );
  }
}
