import 'package:flutter/material.dart';
import '../blocs/session/session_state.dart';

/// Persistent overlay showing active session info when navigating away
/// from the active session screen.
///
/// Displays program name, elapsed time, and Finish/Abandon controls.
/// Floats above all content via Stack overlay.
class SessionStatusBar extends StatelessWidget {
  final SessionActive sessionState;
  final VoidCallback? onFinish;
  final VoidCallback? onAbandon;
  final VoidCallback? onTap;

  const SessionStatusBar({
    super.key,
    required this.sessionState,
    this.onFinish,
    this.onAbandon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SafeArea(
        top: false,
        child: Container(
          height: kToolbarHeight, // ~56px, matches AppBar
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    // Program name
                    Expanded(
                      child: Text(
                        sessionState.session.programName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // Timer
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.onPrimaryContainer.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        sessionState.formattedTime,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          fontSize: 16,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Abandon button with extra touch target
                    SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: onAbandon,
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Abandon'),
                      ),
                    ),

                    const SizedBox(width: 4),

                    // Finish button
                    FilledButton.tonal(
                      onPressed: onFinish,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 36),
                      ),
                      child: const Text('Finish'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
