import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/screens/program_detail_screen.dart';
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
        restDurationSeconds: 120,
        usesDefaultRestDuration: false,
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

  Future<void> pumpDetail(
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
      initialLocation: '/program/p1',
      routes: [
        GoRoute(
          path: '/program/edit/:id',
          builder: (_, state) => ProgramEditorScreen(
            programId: state.pathParameters['id']!,
            programRepository: repository,
          ),
        ),
        GoRoute(
          path: '/program/:id',
          builder: (_, state) => ProgramDetailScreen(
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

  testWidgets(
    'Copy from detail persists an independent copy and opens it in the editor',
    (tester) async {
      await pumpDetail(tester);

      expect(find.text('Push Day'), findsOneWidget);

      await tester.tap(find.byTooltip('Copy Program'));
      await tester.pumpAndSettle();

      // Persisted before navigation: the editor loaded the copy from storage.
      final programs = await repository.getAll();
      expect(programs, hasLength(2));
      final copy = programs.singleWhere((p) => p.id != 'p1');
      expect(copy.name, 'Push Day (copy)');
      expect(copy.exercises.single.name, 'Bench Press');
      expect(copy.exercises.single.id, isNot('e1'));
      expect(copy.exercises.single.sets.single.id, isNot('s1'));
      expect(copy.exercises.single.restDurationSeconds, 120);
      expect(copy.exercises.single.usesDefaultRestDuration, isFalse);

      // The existing edit flow for the new Program, name prefilled.
      expect(find.text('Edit Program'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Push Day (copy)'),
        findsOneWidget,
      );

      // Source untouched by the copy.
      final reloaded = (await repository.getById('p1'))!;
      expect(reloaded.name, 'Push Day');
      expect(reloaded.exercises.single.id, 'e1');
      expect(reloaded.exercises.single.sets.single.id, 's1');
    },
  );

  testWidgets(
    'during an active Session, Edit stays disabled but Copy stays enabled',
    (tester) async {
      await pumpDetail(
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

      IconButton appBarButton(String tooltip) => tester
          .widgetList<IconButton>(find.byType(IconButton))
          .firstWhere((button) => button.tooltip == tooltip);

      expect(appBarButton('Finish active session to edit').onPressed, isNull);
      expect(appBarButton('Copy Program').onPressed, isNotNull);

      await tester.tap(find.byTooltip('Copy Program'));
      await tester.pumpAndSettle();

      final programs = await repository.getAll();
      expect(programs, hasLength(2));
      expect(
        find.widgetWithText(TextFormField, 'Push Day (copy)'),
        findsOneWidget,
      );
    },
  );
}
