import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';
import 'package:ardor/screens/screens.dart';

class MockProgramRepository extends Mock implements ProgramRepository {}

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  late MockProgramRepository programRepository;
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late MockSessionBloc sessionBloc;
  late StreamController<SessionState> stateController;

  setUp(() {
    programRepository = MockProgramRepository();
    sessionBloc = MockSessionBloc();
    stateController = StreamController<SessionState>.broadcast();
  });

  tearDown(() {
    stateController.close();
  });

  testWidgets('Skip button does not pop the ActiveSessionScreen', (
    tester,
  ) async {
    final session = Session(
      id: 's1',
      programId: 'p1',
      programName: 'Test Program',
      startedAt: DateTime.now(),
      exerciseLogs: [
        ExerciseLog(
          id: 'el1',
          exerciseId: 'e1',
          exerciseName: 'Bench Press',
          restDurationSeconds: 90,
          setLogs: [
            SetLog(
              id: 'sl1',
              setNumber: 1,
              targetReps: 10,
              actualReps: 10,
              targetWeight: 60,
              actualWeight: 60,
              completed: false,
            ),
          ],
        ),
      ],
    );

    final sessionActive1 = SessionActive(session: session, elapsedSeconds: 0);

    final sessionActive2 = SessionActive(
      session: session.copyWith(
        restStartedAt: DateTime.now(),
        restDurationSeconds: 90,
      ),
      elapsedSeconds: 10,
    );

    final sessionActive3 = SessionActive(
      session: Session(
        id: sessionActive2.session.id,
        programId: sessionActive2.session.programId,
        programName: sessionActive2.session.programName,
        startedAt: sessionActive2.session.startedAt,
        exerciseLogs: sessionActive2.session.exerciseLogs,
        restStartedAt: null,
        restDurationSeconds: null,
      ),
      elapsedSeconds: 20,
    );

    when(() => sessionBloc.state).thenReturn(sessionActive1);
    whenListen(
      sessionBloc,
      stateController.stream,
      initialState: sessionActive1,
    );

    final router = GoRouter(
      initialLocation: '/session/s1',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Text('Home Screen')),
        ),
        GoRoute(
          path: '/session/:sessionId',
          builder: (context, state) {
            return ActiveSessionScreen(
              sessionId: state.pathParameters['sessionId'],
            );
          },
        ),
      ],
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ProgramRepository>.value(value: programRepository),
        ],
        child: BlocProvider<SessionBloc>.value(
          value: sessionBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify we are on the ActiveSessionScreen
    expect(find.text('Test Program'), findsOneWidget);

    // 3. Complete a set to trigger the rest timer
    // Send state 2
    when(() => sessionBloc.state).thenReturn(sessionActive2);
    stateController.add(sessionActive2);
    await tester.pumpAndSettle();

    // 4. Verify rest timer pill appears in the AppBar
    expect(find.byIcon(Icons.timer), findsOneWidget);

    // 5. Tap the pill to open the bottom sheet
    await tester.tap(find.byIcon(Icons.timer));
    await tester.pumpAndSettle();

    // Verify bottom sheet is open (Skip button is present)
    expect(find.text('Skip'), findsOneWidget);

    // 6. Tap Skip
    // First setup the state change that SkipRest causes
    when(() => sessionBloc.state).thenReturn(sessionActive3);

    await tester.tap(find.text('Skip'));

    // In response to Skip, the app logic does bloc.add(SkipRest()).
    // The bloc asynchronously emits the new state.
    stateController.add(sessionActive3);

    await tester.pumpAndSettle();

    // 7. The bug: Does it return to the home screen?
    // If the bug is fixed, we will see 'Test Program'
    expect(
      find.text('Home Screen'),
      findsNothing,
      reason: 'Should not have popped back to home',
    );
    expect(
      find.text('Test Program'),
      findsOneWidget,
      reason: 'Should still be on active session screen',
    );
    // Also the bottom sheet should be closed
    expect(
      find.text('Skip'),
      findsNothing,
      reason: 'Bottom sheet should be closed',
    );
  });
}
