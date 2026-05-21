import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ardor/blocs/session/session.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/services/notification_bridge.dart';
import 'package:ardor/services/notification_service.dart';
import 'package:ardor/services/notification_tap.dart';
import 'package:go_router/go_router.dart';

class MockGoRouter extends Mock implements GoRouter {}

class _TestNotificationService implements NotificationService {
  final StreamController<NotificationTap> _tapController =
      StreamController<NotificationTap>.broadcast();

  int showSessionCallCount = 0;
  int dismissSessionCallCount = 0;
  int showRestCallCount = 0;
  int dismissRestCallCount = 0;

  @override
  Stream<NotificationTap> get taps => _tapController.stream;

  @override
  Future<void> showSessionNotification() async {
    showSessionCallCount++;
  }

  @override
  Future<void> dismissSessionNotification() async {
    dismissSessionCallCount++;
  }

  @override
  Future<void> showRestTimerExpiredNotification() async {
    showRestCallCount++;
  }

  @override
  Future<void> dismissRestTimerExpiredNotification() async {
    dismissRestCallCount++;
  }

  @override
  Future<void> init() async {}

  @override
  void dispose() {}

  void emitTap() {
    _tapController.add(const NotificationTap());
  }

  void closeController() {
    _tapController.close();
  }
}

void main() {
  late MockGoRouter mockRouter;
  late _TestNotificationService notifService;
  late StreamController<SessionState> stateController;

  setUp(() {
    mockRouter = MockGoRouter();
    notifService = _TestNotificationService();
    stateController = StreamController<SessionState>.broadcast();
  });

  tearDown(() {
    stateController.close();
    notifService.closeController();
  });

  final testSession = Session(
    id: 'session1',
    programId: 'p1',
    programName: 'Push Day',
    startedAt: DateTime(2024, 1, 15, 10, 0),
    exerciseLogs: [],
  );

  group('NotificationBridge', () {
    test('shows session notification when SessionActive emitted', () async {
      final bridge = NotificationBridge(
        notificationService: notifService,
        sessionBloc: _FakeSessionBloc(stateController.stream),
        router: mockRouter,
      );
      bridge.init();

      stateController.add(
        SessionActive(session: testSession, elapsedSeconds: 0),
      );
      await Future.delayed(Duration.zero);

      expect(notifService.showSessionCallCount, 1);
      bridge.dispose();
    });

    test('does not show duplicate session notification', () async {
      final bridge = NotificationBridge(
        notificationService: notifService,
        sessionBloc: _FakeSessionBloc(stateController.stream),
        router: mockRouter,
      );
      bridge.init();

      stateController.add(
        SessionActive(session: testSession, elapsedSeconds: 0),
      );
      stateController.add(
        SessionActive(session: testSession, elapsedSeconds: 1),
      );
      await Future.delayed(Duration.zero);

      expect(notifService.showSessionCallCount, 1);
      bridge.dispose();
    });

    test(
      'dismisses session notification when non-SessionActive emitted',
      () async {
        final bridge = NotificationBridge(
          notificationService: notifService,
          sessionBloc: _FakeSessionBloc(stateController.stream),
          router: mockRouter,
        );
        bridge.init();

        stateController.add(
          SessionActive(session: testSession, elapsedSeconds: 0),
        );
        await Future.delayed(Duration.zero);
        expect(notifService.showSessionCallCount, 1);

        stateController.add(const SessionInitial());
        await Future.delayed(Duration.zero);

        expect(notifService.dismissSessionCallCount, 1);
        bridge.dispose();
      },
    );

    test('shows rest-timer-expired when rest is over', () async {
      final bridge = NotificationBridge(
        notificationService: notifService,
        sessionBloc: _FakeSessionBloc(stateController.stream),
        router: mockRouter,
      );
      bridge.init();

      final restOverSession = Session(
        id: 'session1',
        programId: 'p1',
        programName: 'Push Day',
        startedAt: DateTime(2024, 1, 15, 10, 0),
        exerciseLogs: [],
        restStartedAt: DateTime(2024, 1, 15, 9, 58),
        restDurationSeconds: 90,
      );
      stateController.add(
        SessionActive(session: restOverSession, elapsedSeconds: 0),
      );
      await Future.delayed(Duration.zero);

      expect(notifService.showRestCallCount, 1);
      bridge.dispose();
    });

    test('dismisses rest-timer when session no longer rest-over', () async {
      final bridge = NotificationBridge(
        notificationService: notifService,
        sessionBloc: _FakeSessionBloc(stateController.stream),
        router: mockRouter,
      );
      bridge.init();

      final restOverSession = Session(
        id: 'session1',
        programId: 'p1',
        programName: 'Push Day',
        startedAt: DateTime(2024, 1, 15, 10, 0),
        exerciseLogs: [],
        restStartedAt: DateTime(2024, 1, 15, 9, 58),
        restDurationSeconds: 90,
      );
      stateController.add(
        SessionActive(session: restOverSession, elapsedSeconds: 0),
      );
      await Future.delayed(Duration.zero);
      expect(notifService.showRestCallCount, 1);

      stateController.add(const SessionInitial());
      await Future.delayed(Duration.zero);

      expect(notifService.dismissRestCallCount, 1);
      bridge.dispose();
    });

    test('does not show duplicate rest notification', () async {
      final bridge = NotificationBridge(
        notificationService: notifService,
        sessionBloc: _FakeSessionBloc(stateController.stream),
        router: mockRouter,
      );
      bridge.init();

      final restOverSession = Session(
        id: 'session1',
        programId: 'p1',
        programName: 'Push Day',
        startedAt: DateTime(2024, 1, 15, 10, 0),
        exerciseLogs: [],
        restStartedAt: DateTime(2024, 1, 15, 9, 58),
        restDurationSeconds: 90,
      );
      stateController.add(
        SessionActive(session: restOverSession, elapsedSeconds: 0),
      );
      await Future.delayed(Duration.zero);
      expect(notifService.showRestCallCount, 1);

      stateController.add(
        SessionActive(session: restOverSession, elapsedSeconds: 1),
      );
      await Future.delayed(Duration.zero);
      expect(notifService.showRestCallCount, 1);
      bridge.dispose();
    });

    test('navigates to /session on notification tap', () async {
      when(
        () => mockRouter.routerDelegate,
      ).thenThrow(UnimplementedError('routerDelegate not used in this test'));
      when(() => mockRouter.push('/session')).thenAnswer((_) async {
        return null;
      });

      final bridge = NotificationBridge(
        notificationService: notifService,
        sessionBloc: _FakeSessionBloc(stateController.stream),
        router: mockRouter,
      );
      bridge.init();

      notifService.emitTap();
      await Future.delayed(Duration.zero);

      verify(() => mockRouter.push('/session')).called(1);
      bridge.dispose();
    });

    test('dispose cancels subscriptions and dismisses notifications', () async {
      final bridge = NotificationBridge(
        notificationService: notifService,
        sessionBloc: _FakeSessionBloc(stateController.stream),
        router: mockRouter,
      );
      bridge.init();

      stateController.add(
        SessionActive(session: testSession, elapsedSeconds: 0),
      );
      await Future.delayed(Duration.zero);
      expect(notifService.showSessionCallCount, 1);

      bridge.dispose();

      // After dispose, further emits should not trigger notifications
      stateController.add(
        SessionActive(session: testSession, elapsedSeconds: 1),
      );
      await Future.delayed(Duration.zero);
      expect(notifService.showSessionCallCount, 1);
    });
  });
}

/// A fake [SessionBloc] that only exposes a stream and a dummy state.
/// Used for testing [NotificationBridge] without instantiating the real BLoC.
class _FakeSessionBloc implements SessionBloc {
  @override
  final Stream<SessionState> stream;

  _FakeSessionBloc(this.stream);

  @override
  SessionState get state => const SessionInitial();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
