import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ardor/main.dart';
import 'package:ardor/services/services.dart';

class MockNotificationService extends Mock implements NotificationService {}

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    final notificationService = MockNotificationService();
    when(() => notificationService.init()).thenAnswer((_) async {});
    when(
      () => notificationService.showSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.dismissSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.taps,
    ).thenAnswer((_) => const Stream.empty());
    when(() => notificationService.dispose()).thenReturn(null);

    await tester.pumpWidget(
      GymTrackerApp(notificationService: notificationService),
    );
    await tester.pumpAndSettle();

    // Verify app launches with correct title
    expect(find.text('Ardor'), findsOneWidget);
  });
}
