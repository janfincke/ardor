import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ardor/widgets/rest_timer_pill.dart';

void main() {
  testWidgets('renders countdown digits and timer icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [
              RestTimerPill(
                remainingSeconds: 95,
                totalSeconds: 120,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    // Should show formatted time 01:35 (95 seconds)
    expect(find.text('01:35'), findsOneWidget);
    // Should show a timer icon
    expect(find.byIcon(Icons.timer), findsOneWidget);
    // Should have a CircularProgressIndicator
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows zero countdown at 00:00', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [
              RestTimerPill(
                remainingSeconds: 0,
                totalSeconds: 90,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('00:00'), findsOneWidget);
  });

  testWidgets('progress indicator reflects remaining ratio', (tester) async {
    // 40 of 120 remaining = 0.333 progress (33.3% elapsed)
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [
              RestTimerPill(
                remainingSeconds: 40,
                totalSeconds: 120,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    final progress = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    // value = remaining / total = 40 / 120 ≈ 0.333
    expect(progress.value, closeTo(0.333, 0.01));
  });

  testWidgets('fires onTap callback when tapped', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [
              RestTimerPill(
                remainingSeconds: 60,
                totalSeconds: 90,
                onTap: () => tapped = true,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.timer));
    expect(tapped, isTrue);
  });
}
