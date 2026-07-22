import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ardor/widgets/rest_timer_controls.dart';

void main() {
  testWidgets('renders countdown and control buttons', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RestTimerControls(
            remainingSeconds: 85,
            totalSeconds: 120,
            onDecrement: () {},
            onIncrement: () {},
            onSkip: () {},
          ),
        ),
      ),
    );

    // Should show formatted time 01:25 (85 seconds)
    expect(find.text('01:25'), findsOneWidget);
    // Should have − button
    expect(find.text('−'), findsOneWidget);
    // Should have Skip button
    expect(find.text('Skip'), findsOneWidget);
    // Should have + button
    expect(find.text('+'), findsOneWidget);
  });

  testWidgets('calls onDecrement when − is tapped', (tester) async {
    var decremented = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RestTimerControls(
            remainingSeconds: 60,
            totalSeconds: 90,
            onDecrement: () => decremented = true,
            onIncrement: () {},
            onSkip: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('−'));
    expect(decremented, isTrue);
  });

  testWidgets('calls onIncrement when + is tapped', (tester) async {
    var incremented = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RestTimerControls(
            remainingSeconds: 60,
            totalSeconds: 90,
            onDecrement: () {},
            onIncrement: () => incremented = true,
            onSkip: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('+'));
    expect(incremented, isTrue);
  });

  testWidgets('calls onSkip when Skip is tapped', (tester) async {
    var skipped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RestTimerControls(
            remainingSeconds: 60,
            totalSeconds: 90,
            onDecrement: () {},
            onIncrement: () {},
            onSkip: () => skipped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Skip'));
    expect(skipped, isTrue);
  });

  testWidgets('renders progress indicator with correct ratio', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RestTimerControls(
            remainingSeconds: 40,
            totalSeconds: 120,
            onDecrement: () {},
            onIncrement: () {},
            onSkip: () {},
          ),
        ),
      ),
    );

    final progress = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    // 40 of 120 remaining = 0.333
    expect(progress.value, closeTo(0.333, 0.01));
  });
}
