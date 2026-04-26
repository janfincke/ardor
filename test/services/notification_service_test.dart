import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ardor/services/notification_service.dart';

class MockFlutterLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class FakeNotificationDetails extends Fake implements NotificationDetails {}

void main() {
  late MockFlutterLocalNotificationsPlugin mockPlugin;
  late NotificationService service;

  setUpAll(() {
    registerFallbackValue(FakeNotificationDetails());
  });

  setUp(() {
    mockPlugin = MockFlutterLocalNotificationsPlugin();
    service = NotificationService(plugin: mockPlugin);

    // Default stubs
    when(
      () => mockPlugin.show(
        any(),
        any(),
        any(),
        any(),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});

    when(
      () => mockPlugin.cancel(any(), tag: any(named: 'tag')),
    ).thenAnswer((_) async {});
  });

  group('showSessionNotification', () {
    test(
      'calls plugin.show with id=1, programName as title, body with elapsed',
      () async {
        await service.showSessionNotification(
          programName: 'Push Day',
          elapsed: '12:34',
        );

        final captured = verify(
          () => mockPlugin.show(
            captureAny(),
            captureAny(),
            captureAny(),
            any(),
            payload: any(named: 'payload'),
          ),
        ).captured;

        expect(captured[0], equals(1));
        expect(captured[1], equals('Push Day'));
        expect(captured[2], contains('Active •'));
        expect(captured[2], contains('12:34'));
      },
    );

    test('does not propagate when plugin.show throws', () async {
      when(
        () => mockPlugin.show(
          any(),
          any(),
          any(),
          any(),
          payload: any(named: 'payload'),
        ),
      ).thenThrow(Exception('platform error'));

      // Should complete without throwing.
      await expectLater(
        service.showSessionNotification(
          programName: 'Push Day',
          elapsed: '00:30',
        ),
        completes,
      );
    });
  });

  group('updateSessionNotification', () {
    test('delegates to showSessionNotification (calls plugin.show)', () async {
      await service.updateSessionNotification(
        programName: 'Pull Day',
        elapsed: '05:00',
      );

      final captured = verify(
        () => mockPlugin.show(
          captureAny(),
          captureAny(),
          captureAny(),
          any(),
          payload: any(named: 'payload'),
        ),
      ).captured;

      expect(captured[0], equals(1));
      expect(captured[1], equals('Pull Day'));
      expect(captured[2], contains('05:00'));
    });
  });

  group('dismissSessionNotification', () {
    test('calls plugin.cancel with id=1', () async {
      await service.dismissSessionNotification();

      verify(() => mockPlugin.cancel(1, tag: any(named: 'tag'))).called(1);
    });

    test('does not propagate when plugin.cancel throws', () async {
      when(
        () => mockPlugin.cancel(any(), tag: any(named: 'tag')),
      ).thenThrow(Exception('platform error'));

      await expectLater(service.dismissSessionNotification(), completes);
    });
  });
}
