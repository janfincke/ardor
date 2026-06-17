import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart' as gr;
import 'constants/strings.dart';
import 'blocs/blocs.dart';
import 'repositories/repositories.dart';
import 'router.dart';
import 'theme.dart';
import 'services/services.dart';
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
  final ProgramBloc? programBloc;
  final SessionBloc? sessionBloc;
  final SessionOverlayBloc? sessionOverlayBloc;

  const GymTrackerApp({
    super.key,
    this.inProgressSessionId,
    this.notificationService,
    this.programBloc,
    this.sessionBloc,
    this.sessionOverlayBloc,
  });

  @override
  State<GymTrackerApp> createState() => _GymTrackerAppState();
}

class _GymTrackerAppState extends State<GymTrackerApp> {
  late final gr.GoRouter _router;
  late final ThemeBloc _themeBloc;
  late final NotificationService _notificationService;
  NotificationBridge? _notificationBridge;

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

    // If a test SessionBloc is provided, initialize the bridge now.
    if (widget.sessionBloc != null) {
      _notificationBridge = NotificationBridge(
        notificationService: _notificationService,
        sessionBloc: widget.sessionBloc!,
        router: _router,
      );
      _notificationBridge!.init();
    }
  }

  @override
  void dispose() {
    _notificationBridge?.dispose();
    _notificationService.dispose();
    _themeBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _themeBloc),
        if (widget.programBloc != null)
          BlocProvider<ProgramBloc>.value(value: widget.programBloc!)
        else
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
              // Initialize NotificationBridge now that SessionBloc exists.
              _notificationBridge = NotificationBridge(
                notificationService: _notificationService,
                sessionBloc: sessionBloc,
                router: _router,
              );
              _notificationBridge!.init();
              return sessionBloc;
            },
          ),
        if (widget.sessionOverlayBloc != null)
          BlocProvider<SessionOverlayBloc>.value(
            value: widget.sessionOverlayBloc!,
          )
        else
          BlocProvider(
            create: (context) => SessionOverlayBloc(
              sessionBloc: context.read<SessionBloc>(),
              sessionStore: SqliteSessionStore(),
              router: _router,
            ),
          ),
      ],
      child: BlocBuilder<ThemeBloc, ThemeState>(
        builder: (context, themeState) {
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
                  child: SessionOverlayWidget(
                    key: const ValueKey('overlay'),
                    router: _router,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
