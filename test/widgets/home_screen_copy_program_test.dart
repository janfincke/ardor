import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/screens/home_screen.dart';
import 'package:ardor/screens/program_editor_screen.dart';

import '../fakes/fake_program_repository.dart';

class MockProgramBloc extends MockBloc<ProgramEvent, ProgramState>
    implements ProgramBloc {}

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  late MockProgramBloc programBloc;
  late MockSessionBloc sessionBloc;
  late FakeProgramRepository repository;

  final source = Program(
    id: 'p1',
    name: 'Push Day',
    createdAt: DateTime(2026, 1, 1, 12),
    exercises: const [
      Exercise(
        id: 'e1',
        name: 'Bench Press',
        sets: [ExerciseSet(id: 's1', reps: 8, weight: 80.0)],
      ),
    ],
  );

  setUp(() {
    programBloc = MockProgramBloc();
    sessionBloc = MockSessionBloc();
    repository = FakeProgramRepository([source]);
    whenListen<ProgramState>(
      programBloc,
      const Stream.empty(),
      initialState: ProgramLoaded([source]),
    );
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    SessionState sessionState = const SessionInitial(),
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    whenListen<SessionState>(
      sessionBloc,
      const Stream.empty(),
      initialState: sessionState,
    );

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => HomeScreen(programRepository: repository),
        ),
        GoRoute(
          path: '/program/edit/:id',
          builder: (_, state) => ProgramEditorScreen(
            programId: state.pathParameters['id']!,
            programRepository: repository,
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
  }

  Future<void> tapRowCopy(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Copy from the home list menu persists a copy and opens it in the editor',
    (tester) async {
      await pumpHome(tester);

      expect(find.text('Push Day'), findsOneWidget);

      await tapRowCopy(tester);

      final programs = await repository.getAll();
      expect(programs, hasLength(2));
      final copy = programs.singleWhere((p) => p.id != 'p1');
      expect(copy.name, 'Push Day (copy)');
      expect(copy.exercises.single.id, isNot('e1'));
      expect(copy.exercises.single.sets.single.id, isNot('s1'));

      final reloaded = (await repository.getById('p1'))!;
      expect(reloaded.name, 'Push Day');
      expect(reloaded.exercises.single.id, 'e1');

      verify(() => programBloc.add(const LoadPrograms())).called(1);

      expect(find.text('Edit Program'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Push Day (copy)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'during an active Session, row Edit stays disabled but Copy stays enabled',
    (tester) async {
      await pumpHome(
        tester,
        sessionState: SessionActive(
          session: Session(
            id: 'sess1',
            programId: 'p1',
            programName: 'Push Day',
            startedAt: DateTime(2026, 7, 22, 10),
            exerciseLogs: const [],
          ),
          elapsedSeconds: 0,
        ),
      );

      final editButton = tester
          .widgetList<IconButton>(find.byType(IconButton))
          .firstWhere(
            (button) => button.tooltip == 'Finish active session to edit',
          );
      expect(editButton.onPressed, isNull);

      await tapRowCopy(tester);

      final programs = await repository.getAll();
      expect(programs, hasLength(2));
      expect(programs.singleWhere((p) => p.id != 'p1').name, 'Push Day (copy)');
      expect(
        find.widgetWithText(TextFormField, 'Push Day (copy)'),
        findsOneWidget,
      );
    },
  );
}
