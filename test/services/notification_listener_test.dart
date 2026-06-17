import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

class MockProgramBloc extends MockBloc<ProgramEvent, ProgramState>
    implements ProgramBloc {}

class MockSessionOverlayBloc
    extends MockBloc<SessionOverlayEvent, SessionOverlayState>
    implements SessionOverlayBloc {}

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

MockSessionOverlayBloc _mockOverlayBloc() {
  final bloc = MockSessionOverlayBloc();
  when(() => bloc.state).thenReturn(const OverlayHidden());
  when(
    () => bloc.stream,
  ).thenAnswer((_) => Stream.fromIterable([const OverlayHidden()]));
  when(() => bloc.close()).thenAnswer((_) async {});
  return bloc;
}

MockProgramBloc mockProgramBloc() {
  final bloc = MockProgramBloc();
  whenListen<ProgramState>(
    bloc,
    const Stream.empty(),
    initialState: const ProgramLoaded([]),
  );
  return bloc;
}

// ---------------------------------------------------------------------------
// Widget under test
// ---------------------------------------------------------------------------

Widget _buildApp({
  required MockSessionBloc sessionBloc,
  required MockNotificationService notificationService,
  MockSessionOverlayBloc? overlayBloc,
}) {
  return GymTrackerApp(
    sessionBloc: sessionBloc,
    sessionOverlayBloc: overlayBloc ?? _mockOverlayBloc(),
    notificationService: notificationService,
    programBloc: mockProgramBloc(),
  );
}

void main() {
  late MockSessionBloc sessionBloc;
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late MockNotificationService notificationService;

  setUp(() {
    sessionBloc = MockSessionBloc();
    notificationService = MockNotificationService();

    when(
      () => notificationService.showSessionNotification(),
    ).thenAnswer((_) async {});

    when(
      () => notificationService.dismissSessionNotification(),
    ).thenAnswer((_) async {});

    when(
      () => notificationService.showRestTimerExpiredNotification(),
    ).thenAnswer((_) async {});

    when(
      () => notificationService.dismissRestTimerExpiredNotification(),
    ).thenAnswer((_) async {});

    when(
      () => notificationService.taps,
    ).thenAnswer((_) => const Stream.empty());
    when(() => notificationService.dispose()).thenReturn(null);
  });

  testWidgets(
    'SessionActive emitted → showSessionNotification called with programName',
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

      verify(() => notificationService.showSessionNotification()).called(1);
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

  testWidgets(
    'Rest timer expiry transition → showRestTimerExpiredNotification called',
    (tester) async {
      whenListen<SessionState>(
        sessionBloc,
        Stream.fromIterable([
          _active(elapsedSeconds: 0),
          SessionActive(
            session: _makeSession().copyWith(
              restStartedAt: DateTime(2024, 1, 1, 0, 0),
              restDurationSeconds: 0,
            ),
            elapsedSeconds: 1,
          ),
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

      verify(
        () => notificationService.showRestTimerExpiredNotification(),
      ).called(1);
    },
  );

  testWidgets('Rest timer expiry fires only once', (tester) async {
    final expiredState = SessionActive(
      session: _makeSession().copyWith(
        restStartedAt: DateTime(2024, 1, 1, 0, 0),
        restDurationSeconds: 0,
      ),
      elapsedSeconds: 1,
    );
    whenListen<SessionState>(
      sessionBloc,
      Stream.fromIterable([
        _active(elapsedSeconds: 0),
        expiredState,
        expiredState,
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

    verify(
      () => notificationService.showRestTimerExpiredNotification(),
    ).called(1);
  });

  testWidgets(
    'Session ends after rest timer expiry → dismissRestTimerExpiredNotification called',
    (tester) async {
      final expiredState = SessionActive(
        session: _makeSession().copyWith(
          restStartedAt: DateTime(2024, 1, 1, 0, 0),
          restDurationSeconds: 0,
        ),
        elapsedSeconds: 1,
      );
      whenListen<SessionState>(
        sessionBloc,
        Stream.fromIterable([
          _active(elapsedSeconds: 0),
          expiredState,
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

      verify(
        () => notificationService.dismissRestTimerExpiredNotification(),
      ).called(1);
    },
  );
}
