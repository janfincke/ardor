import 'package:flutter_test/flutter_test.dart';
import 'package:gym_session_tracker/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const GymTrackerApp());
    await tester.pumpAndSettle();

    // Verify app launches with correct title
    expect(find.text('Gym Tracker'), findsOneWidget);
  });
}
