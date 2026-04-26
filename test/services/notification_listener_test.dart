import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/main.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/services/services.dart';

// ---------------------------------------------------------------------------
// Mocks
// ---------------------------------------------------------------------------

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

class MockNotificationService extends Mock implements NotificationService {}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Session _makeSession({String programName = 'Push Day'}) => Session(
  id: 'sid',
  programId: 'pid',
  programName: programName,
  startedAt: DateTime(2024, 1, 1),
  exerciseLogs: const [],
);

SessionActive _active({
  int elapsedSeconds = 0,
  String programName = 'Push Day',
}) => SessionActive(
  session: _makeSession(programName: programName),
  elapsedSeconds: elapsedSeconds,
);

// ---------------------------------------------------------------------------
// Widget under test
//
// Pass sessionBloc directly into GymTrackerApp so the BlocListener inside
// uses the mock rather than the internally-created SessionBloc.
// ---------------------------------------------------------------------------

Widget _buildApp({
  required MockSessionBloc sessionBloc,
  required MockNotificationService notificationService,
}) {
  return GymTrackerApp(
    sessionBloc: sessionBloc,
    notificationService: notificationService,
  );
}

void main() {
  late MockSessionBloc sessionBloc;
  late MockNotificationService notificationService;

  setUp(() {
    sessionBloc = MockSessionBloc();
    notificationService = MockNotificationService();

    when(
      () => notificationService.showSessionNotification(
        programName: any(named: 'programName'),
        elapsed: any(named: 'elapsed'),
      ),
    ).thenAnswer((_) async {});

    when(
      () => notificationService.updateSessionNotification(
        programName: any(named: 'programName'),
        elapsed: any(named: 'elapsed'),
      ),
    ).thenAnswer((_) async {});

    when(
      () => notificationService.dismissSessionNotification(),
    ).thenAnswer((_) async {});
  });

  testWidgets(
    'SessionActive emitted → showSessionNotification called with programName and elapsed',
    (tester) async {
      whenListen<SessionState>(
        sessionBloc,
        Stream.fromIterable([_active(elapsedSeconds: 0)]),
        initialState: const SessionInitial(),
      );

      await tester.pumpWidget(
        _buildApp(
          sessionBloc: sessionBloc,
          notificationService: notificationService,
        ),
      );
      await tester.pump();

      verify(
        () => notificationService.showSessionNotification(
          programName: 'Push Day',
          elapsed: any(named: 'elapsed'),
        ),
      ).called(1);
    },
  );

  testWidgets(
    'Every SessionActive emission → showSessionNotification called each time',
    (tester) async {
      whenListen<SessionState>(
        sessionBloc,
        Stream.fromIterable([
          _active(elapsedSeconds: 0),
          _active(elapsedSeconds: 1),
          _active(elapsedSeconds: 2),
        ]),
        initialState: const SessionInitial(),
      );

      await tester.pumpWidget(
        _buildApp(
          sessionBloc: sessionBloc,
          notificationService: notificationService,
        ),
      );
      await tester.pump();

      // Called once per emission — real-time update every second.
      verify(
        () => notificationService.showSessionNotification(
          programName: any(named: 'programName'),
          elapsed: any(named: 'elapsed'),
        ),
      ).called(3);
    },
  );

  testWidgets(
    'SessionInitial after SessionActive → dismissSessionNotification called',
    (tester) async {
      whenListen<SessionState>(
        sessionBloc,
        Stream.fromIterable([
          _active(elapsedSeconds: 0),
          const SessionInitial(),
        ]),
        initialState: const SessionInitial(),
      );

      await tester.pumpWidget(
        _buildApp(
          sessionBloc: sessionBloc,
          notificationService: notificationService,
        ),
      );
      await tester.pump();

      verify(() => notificationService.dismissSessionNotification()).called(1);
    },
  );

  testWidgets(
    'SessionCompleted after SessionActive → dismissSessionNotification called',
    (tester) async {
      final completedSession = _makeSession().copyWith(
        completedAt: DateTime(2024, 1, 1, 1),
      );
      whenListen<SessionState>(
        sessionBloc,
        Stream.fromIterable([
          _active(elapsedSeconds: 0),
          SessionCompleted(completedSession),
        ]),
        initialState: const SessionInitial(),
      );

      await tester.pumpWidget(
        _buildApp(
          sessionBloc: sessionBloc,
          notificationService: notificationService,
        ),
      );
      await tester.pump();

      verify(() => notificationService.dismissSessionNotification()).called(1);
    },
  );
}
