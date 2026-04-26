import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:gym_session_tracker/blocs/session/session.dart';
import 'package:gym_session_tracker/models/models.dart';
import 'package:gym_session_tracker/repositories/repositories.dart';

class MockSessionRepository extends Mock implements SessionRepository {}

class FakeSession extends Fake implements Session {}

class FakeExerciseLog extends Fake implements ExerciseLog {}

class FakeSetLog extends Fake implements SetLog {}

void main() {
  late MockSessionRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(FakeSession());
    registerFallbackValue(FakeExerciseLog());
    registerFallbackValue(FakeSetLog());
  });

  final testProgram = Program(
    id: 'p1',
    name: 'Push Day',
    exercises: const [
      Exercise(
        id: 'e1',
        name: 'Bench Press',
        sets: [
          ExerciseSet(id: 'set1', reps: 10, weight: 80.0),
          ExerciseSet(id: 'set2', reps: 10, weight: 80.0),
          ExerciseSet(id: 'set3', reps: 10, weight: 80.0),
        ],
      ),
      Exercise(
        id: 'e2',
        name: 'OHP',
        sets: [
          ExerciseSet(id: 'set4', reps: 8, weight: 40.0),
          ExerciseSet(id: 'set5', reps: 8, weight: 40.0),
          ExerciseSet(id: 'set6', reps: 8, weight: 40.0),
        ],
      ),
    ],
    createdAt: DateTime(2024, 1, 15),
  );

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    mockRepository = MockSessionRepository();
  });

  group('SessionBloc', () {
    blocTest<SessionBloc, SessionState>(
      'emits [SessionLoading, SessionActive] when StartSession succeeds',
      build: () {
        when(() => mockRepository.create(any())).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      act: (bloc) => bloc.add(StartSession(testProgram)),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        const SessionLoading(),
        isA<SessionActive>()
            .having((s) => s.session.programName, 'programName', 'Push Day')
            .having((s) => s.expandedExerciseIds.length, 'expanded count', 1),
      ],
    );

    blocTest<SessionBloc, SessionState>(
      'expands first exercise by default on StartSession',
      build: () {
        when(() => mockRepository.create(any())).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      act: (bloc) => bloc.add(StartSession(testProgram)),
      wait: const Duration(milliseconds: 100),
      verify: (bloc) {
        final state = bloc.state as SessionActive;
        expect(state.expandedExerciseIds.isNotEmpty, true);
        expect(
          state.session.exerciseLogs.first.id,
          state.expandedExerciseIds.first,
        );
      },
    );

    blocTest<SessionBloc, SessionState>(
      'emits SessionError when StartSession fails',
      build: () {
        when(
          () => mockRepository.create(any()),
        ).thenThrow(Exception('DB error'));
        return SessionBloc(sessionRepository: mockRepository);
      },
      act: (bloc) => bloc.add(StartSession(testProgram)),
      expect: () => [const SessionLoading(), isA<SessionError>()],
    );

    blocTest<SessionBloc, SessionState>(
      'emits SessionCompleted when FinishSession succeeds',
      build: () {
        when(() => mockRepository.create(any())).thenAnswer((_) async {});
        when(
          () => mockRepository.completeSession(any(), any()),
        ).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      act: (bloc) async {
        bloc.add(StartSession(testProgram));
        await Future.delayed(const Duration(milliseconds: 100));
        bloc.add(const FinishSession());
      },
      wait: const Duration(milliseconds: 200),
      expect: () => [
        const SessionLoading(),
        isA<SessionActive>(),
        isA<SessionCompleted>(),
      ],
    );

    blocTest<SessionBloc, SessionState>(
      'does not emit SessionCompleted if ResetSession interrupts FinishSession',
      build: () {
        when(() => mockRepository.create(any())).thenAnswer((_) async {});
        // Simulate slow complete to allow ResetSession to process first
        when(
          () => mockRepository.completeSession(any(), any()),
        ).thenAnswer((_) => Future.delayed(const Duration(milliseconds: 100)));
        return SessionBloc(sessionRepository: mockRepository);
      },
      act: (bloc) async {
        bloc.add(StartSession(testProgram));
        await Future.delayed(const Duration(milliseconds: 50));

        bloc.add(const FinishSession());
        bloc.add(const ResetSession());
      },
      wait: const Duration(milliseconds: 300),
      expect: () => [
        const SessionLoading(),
        isA<SessionActive>(),
        isA<SessionInitial>(),
      ],
    );

    blocTest<SessionBloc, SessionState>(
      'auto-collapses exercise when all sets complete',
      build: () {
        when(() => mockRepository.create(any())).thenAnswer((_) async {});
        when(
          () => mockRepository.saveSetLog(any(), any(), any()),
        ).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      act: (bloc) async {
        bloc.add(StartSession(testProgram));
        await Future.delayed(const Duration(milliseconds: 100));

        final state = bloc.state as SessionActive;
        final exerciseLogId = state.session.exerciseLogs.first.id;

        // Complete all sets for first exercise (3 sets)
        for (int i = 1; i <= 3; i++) {
          bloc.add(
            CompleteSet(
              exerciseLogId: exerciseLogId,
              setNumber: i,
              actualReps: 10,
              actualWeight: 80,
            ),
          );
          await Future.delayed(const Duration(milliseconds: 10));
        }
      },
      wait: const Duration(milliseconds: 300),
      verify: (bloc) {
        final state = bloc.state as SessionActive;
        // First exercise should be collapsed (all sets done)
        expect(
          state.expandedExerciseIds.contains(
            state.session.exerciseLogs.first.id,
          ),
          false,
        );
      },
    );
  });
}
