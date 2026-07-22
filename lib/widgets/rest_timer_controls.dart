import 'package:flutter/material.dart';

/// Modal bottom sheet content for the active rest timer.
///
/// Displays a large circular countdown with formatted time in the center,
/// along with − / Skip / + control buttons.
class RestTimerControls extends StatelessWidget {
  final int remainingSeconds;
  final int totalSeconds;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onSkip;

  const RestTimerControls({
    super.key,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.onDecrement,
    required this.onIncrement,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final clampedRemaining = remainingSeconds.clamp(0, totalSeconds);
    final progress = totalSeconds > 0 ? clampedRemaining / totalSeconds : 0.0;
    final minutes = clampedRemaining ~/ 60;
    final secs = clampedRemaining % 60;
    final display =
        '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Large circular countdown with progress ring + time in center
          SizedBox(
            width: 160,
            height: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 160,
                  height: 160,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 8,
                    color: Theme.of(context).colorScheme.primary,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                  ),
                ),
                Text(
                  display,
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Control buttons: − | Skip | +
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filled(
                onPressed: onDecrement,
                icon: const Text(
                  '−',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 24),
              FilledButton(onPressed: onSkip, child: const Text('Skip')),
              const SizedBox(width: 24),
              IconButton.filled(
                onPressed: onIncrement,
                icon: const Text(
                  '+',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
