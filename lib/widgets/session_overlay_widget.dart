import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../blocs/blocs.dart';
import '../constants/strings.dart';
import '../router.dart';
import '../utils/session_utils.dart';
import '../widgets/session_status_bar.dart';

/// Thin widget that bridges [GoRouter] listenability into
/// [SessionOverlayBloc] events and renders the current overlay state.
class SessionOverlayWidget extends StatefulWidget {
  final GoRouter router;

  const SessionOverlayWidget({super.key, required this.router});

  @override
  State<SessionOverlayWidget> createState() => _SessionOverlayWidgetState();
}

class _SessionOverlayWidgetState extends State<SessionOverlayWidget> {
  bool _finishOpen = false;
  bool _abandonOpen = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.router.routerDelegate,
      builder: (context, _) {
        final currentPath = widget
            .router
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation;
        context.read<SessionOverlayBloc>().add(RouteChanged(currentPath));

        return BlocBuilder<SessionOverlayBloc, SessionOverlayState>(
          builder: (context, state) {
            return switch (state) {
              OverlayHidden() => const SizedBox.shrink(),
              OverlayVisible(:final session) => _buildVisibleBar(
                context,
                session,
              ),
              OverlayError(:final message) => _buildErrorSnackBar(
                context,
                message,
              ),
            };
          },
        );
      },
    );
  }

  Widget _buildVisibleBar(BuildContext context, SessionActive session) {
    return SessionStatusBar(
      sessionState: session,
      onTap: () => widget.router.push('/session'),
      onFinish: () => _handleFinish(context, session),
      onAbandon: () => _handleAbandon(context),
    );
  }

  void _handleFinish(BuildContext context, SessionActive session) {
    if (_finishOpen) return;
    _finishOpen = true;

    void finish() {
      _finishOpen = false;
      context.read<SessionOverlayBloc>().add(const FinishRequested());
    }

    if (!hasUnfinishedSets(session)) {
      finish();
      return;
    }

    final dialogContext = rootNavigatorKey.currentContext;
    if (dialogContext == null) {
      _finishOpen = false;
      return;
    }

    final count = unfinishedSetCount(session);
    showDialog<bool>(
      context: dialogContext,
      builder: (context) => AlertDialog(
        title: const Text(Strings.finishSessionTitle),
        content: Text(
          'You have $count unfinished set${count == 1 ? '' : 's'}. Finish anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Finish'),
          ),
        ],
      ),
    ).then((shouldFinish) {
      _finishOpen = false;
      if (shouldFinish == true && context.mounted) {
        context.read<SessionOverlayBloc>().add(const FinishRequested());
      }
    });
  }

  void _handleAbandon(BuildContext context) {
    if (_abandonOpen) return;
    _abandonOpen = true;

    final dialogContext = rootNavigatorKey.currentContext;
    if (dialogContext == null) {
      _abandonOpen = false;
      return;
    }

    showDialog<bool>(
          context: dialogContext,
          builder: (context) => AlertDialog(
            title: const Text(Strings.abandonSessionTitle),
            content: const Text(Strings.abandonSessionBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Go Back'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                child: const Text('Abandon'),
              ),
            ],
          ),
        )
        .then((_) {
          _abandonOpen = false;
        })
        .then((shouldAbandon) {
          if (shouldAbandon == true && context.mounted) {
            context.read<SessionOverlayBloc>().add(const AbandonRequested());
          }
        });
  }

  Widget _buildErrorSnackBar(BuildContext context, String message) {
    // Show a SnackBar and return an empty widget.
    // Use addPostFrameCallback to avoid build-phase issues.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () {
              context.read<SessionOverlayBloc>().add(const RetryFinish());
            },
          ),
          duration: const Duration(seconds: 10),
        ),
      );
    });
    return const SizedBox.shrink();
  }
}
