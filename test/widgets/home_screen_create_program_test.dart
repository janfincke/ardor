import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/screens/home_screen.dart';

class MockProgramBloc extends MockBloc<ProgramEvent, ProgramState>
    implements ProgramBloc {}

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  late MockProgramBloc programBloc;
  late MockSessionBloc sessionBloc;

  setUp(() {
    programBloc = MockProgramBloc();
    sessionBloc = MockSessionBloc();
    whenListen<SessionState>(
      sessionBloc,
      const Stream.empty(),
      initialState: const SessionInitial(),
    );
  });

  testWidgets(
    'home shows a tappable create-program control when programs already exist',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final existing = Program(
        id: 'p1',
        name: 'test',
        exercises: const [
          Exercise(
            id: 'e1',
            name: 'Bench',
            sets: [ExerciseSet(id: 's1', reps: 10)],
            restDurationSeconds: 90,
          ),
        ],
        createdAt: DateTime(2026, 1, 1),
      );

      whenListen<ProgramState>(
        programBloc,
        const Stream.empty(),
        initialState: ProgramLoaded([existing]),
      );

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const HomeScreen(),
          ),
          GoRoute(
            path: '/program/new',
            builder: (_, _) => const Scaffold(
              body: Text('New Program Screen'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ProgramBloc>.value(value: programBloc),
            BlocProvider<SessionBloc>.value(value: sessionBloc),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('test'), findsOneWidget);

      // Empty-state "Create Program" is gone once a program exists; users still
      // need a way to create another program (FAB / create control).
      final createControl = find.byType(FloatingActionButton);
      expect(
        createControl.hitTestable(),
        findsOneWidget,
        reason:
            'After the first program exists, home must still show a visible '
            'create-program control so users can add another program.',
      );

      await tester.tap(createControl.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('New Program Screen'), findsOneWidget);
    },
  );
}
