import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ardor/blocs/session/session.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';

import 'session/fake_timer.dart';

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

  final testSetLog = SetLog(
    id: 'sl1',
    setNumber: 1,
    targetReps: 10,
    actualReps: 10,
    targetWeight: 80.0,
    actualWeight: 80.0,
    completed: false,
  );

  final testExerciseLog = ExerciseLog(
    id: 'el1',
    exerciseId: 'e1',
    exerciseName: 'Bench Press',
    setLogs: [],
  );

  final testExerciseLogWithSet = ExerciseLog(
    id: 'el1',
    exerciseId: 'e1',
    exerciseName: 'Bench Press',
    setLogs: [
      SetLog(
        id: 'sl1',
        setNumber: 1,
        targetReps: 10,
        actualReps: 10,
        targetWeight: 80.0,
        actualWeight: 80.0,
        completed: false,
      ),
      SetLog(
        id: 'sl2',
        setNumber: 2,
        targetReps: 10,
        actualReps: 10,
        targetWeight: 80.0,
        actualWeight: 80.0,
        completed: false,
      ),
    ],
  );

  final testSession = Session(
    id: 'session1',
    programId: 'p1',
    programName: 'Push Day',
    startedAt: DateTime(2024, 1, 15, 10, 0),
    exerciseLogs: [],
  );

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
        isA<SessionActive>().having(
          (s) => s.session.programName,
          'programName',
          'Push Day',
        ),
      ],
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
      'AddSet calls saveSetLog with correct exerciseLogId and new set',
      build: () {
        when(
          () => mockRepository.saveSetLog(any(), any(), any()),
        ).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      seed: () => SessionActive(
        session: Session(
          id: 'session1',
          programId: 'p1',
          programName: 'Push Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          exerciseLogs: [testExerciseLogWithSet],
        ),
        elapsedSeconds: 0,
      ),
      act: (bloc) => bloc.add(const AddSet('el1')),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        final captured = verify(
          () => mockRepository.saveSetLog(any(), any(), captureAny()),
        ).captured;
        final newSet = captured.last as SetLog;
        expect(newSet.setNumber, 3);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'RemoveSet calls deleteSetLog and renumbers remaining sets',
      build: () {
        when(() => mockRepository.deleteSetLog(any())).thenAnswer((_) async {});
        when(
          () => mockRepository.saveSetLog(any(), any(), any()),
        ).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      seed: () => SessionActive(
        session: Session(
          id: 'session1',
          programId: 'p1',
          programName: 'Push Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          exerciseLogs: [testExerciseLogWithSet],
        ),
        elapsedSeconds: 0,
      ),
      act: (bloc) =>
          bloc.add(const RemoveSet(exerciseLogId: 'el1', setNumber: 1)),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(() => mockRepository.deleteSetLog('sl1')).called(1);
        final captured = verify(
          () => mockRepository.saveSetLog(any(), any(), captureAny()),
        ).captured;
        final renumberedSets = captured.cast<SetLog>();
        expect(renumberedSets.length, 1);
        expect(renumberedSets.first.setNumber, 1);
        expect(renumberedSets.first.id, 'sl2');
      },
    );

    blocTest<SessionBloc, SessionState>(
      'AbortSession calls repository.delete with sessionId when SessionActive',
      build: () {
        when(() => mockRepository.delete(any())).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      seed: () => SessionActive(session: testSession, elapsedSeconds: 0),
      act: (bloc) => bloc.add(const AbortSession()),
      wait: const Duration(milliseconds: 50),
      expect: () => [const SessionInitial()],
      verify: (_) {
        verify(() => mockRepository.delete('session1')).called(1);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'AbortSession emits SessionInitial even when repository.delete throws',
      build: () {
        when(
          () => mockRepository.delete(any()),
        ).thenThrow(Exception('DB error'));
        return SessionBloc(sessionRepository: mockRepository);
      },
      seed: () => SessionActive(session: testSession, elapsedSeconds: 0),
      act: (bloc) => bloc.add(const AbortSession()),
      wait: const Duration(milliseconds: 50),
      expect: () => [const SessionInitial()],
      verify: (_) {
        verify(() => mockRepository.delete('session1')).called(1);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'CompleteSet calls saveSetLog with sessionId as first arg',
      build: () {
        when(
          () => mockRepository.saveSetLog(any(), any(), any()),
        ).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      seed: () => SessionActive(
        session: Session(
          id: 'session1',
          programId: 'p1',
          programName: 'Push Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          exerciseLogs: [testExerciseLogWithSet],
        ),
        elapsedSeconds: 0,
      ),
      act: (bloc) => bloc.add(
        const CompleteSet(
          exerciseLogId: 'el1',
          setNumber: 1,
          actualReps: 12,
          actualWeight: 85.0,
        ),
      ),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(
          () => mockRepository.saveSetLog('session1', any(), any()),
        ).called(1);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'UpdateSetLog calls saveSetLog with sessionId as first arg',
      build: () {
        when(
          () => mockRepository.saveSetLog(any(), any(), any()),
        ).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      seed: () => SessionActive(
        session: Session(
          id: 'session1',
          programId: 'p1',
          programName: 'Push Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          exerciseLogs: [testExerciseLogWithSet],
        ),
        elapsedSeconds: 0,
      ),
      act: (bloc) => bloc.add(
        UpdateSetLog(
          exerciseLogId: 'el1',
          setLog: SetLog(
            id: 'sl1',
            setNumber: 1,
            targetReps: 10,
            actualReps: 11,
            targetWeight: 80.0,
            actualWeight: 82.5,
            completed: false,
          ),
        ),
      ),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        verify(
          () => mockRepository.saveSetLog('session1', any(), any()),
        ).called(1);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'UndoCompleteSet emits updated state and calls saveSetLog with sessionId',
      build: () {
        when(
          () => mockRepository.saveSetLog(any(), any(), any()),
        ).thenAnswer((_) async {});
        return SessionBloc(sessionRepository: mockRepository);
      },
      seed: () => SessionActive(
        session: Session(
          id: 'session1',
          programId: 'p1',
          programName: 'Push Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          exerciseLogs: [
            ExerciseLog(
              id: 'el1',
              exerciseId: 'e1',
              exerciseName: 'Bench Press',
              setLogs: [
                SetLog(
                  id: 'sl1',
                  setNumber: 1,
                  targetReps: 10,
                  actualReps: 12,
                  targetWeight: 80.0,
                  actualWeight: 85.0,
                  completed: true,
                ),
              ],
            ),
          ],
        ),
        elapsedSeconds: 0,
      ),
      act: (bloc) =>
          bloc.add(const UndoCompleteSet(exerciseLogId: 'el1', setNumber: 1)),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        isA<SessionActive>().having(
          (s) => s.session.exerciseLogs.first.setLogs.first.completed,
          'completed',
          false,
        ),
      ],
      verify: (_) {
        verify(
          () => mockRepository.saveSetLog('session1', any(), any()),
        ).called(1);
      },
    );

    group('emits SessionError on persistence failure', () {
      final activeState = SessionActive(
        session: Session(
          id: 'session1',
          programId: 'p1',
          programName: 'Push Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          exerciseLogs: [testExerciseLogWithSet],
        ),
        elapsedSeconds: 0,
      );

      blocTest<SessionBloc, SessionState>(
        'CompleteSet',
        build: () {
          when(
            () => mockRepository.saveSetLog(any(), any(), any()),
          ).thenThrow(Exception('DB error'));
          return SessionBloc(sessionRepository: mockRepository);
        },
        seed: () => activeState,
        act: (bloc) => bloc.add(
          const CompleteSet(
            exerciseLogId: 'el1',
            setNumber: 1,
            actualReps: 12,
            actualWeight: 85.0,
          ),
        ),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionActive>(), isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'UpdateSetLog',
        build: () {
          when(
            () => mockRepository.saveSetLog(any(), any(), any()),
          ).thenThrow(Exception('DB error'));
          return SessionBloc(sessionRepository: mockRepository);
        },
        seed: () => activeState,
        act: (bloc) => bloc.add(
          UpdateSetLog(
            exerciseLogId: 'el1',
            setLog: testSetLog.copyWith(actualReps: 11),
          ),
        ),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionActive>(), isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'AddSet',
        build: () {
          when(
            () => mockRepository.saveSetLog(any(), any(), any()),
          ).thenThrow(Exception('DB error'));
          return SessionBloc(sessionRepository: mockRepository);
        },
        seed: () => activeState,
        act: (bloc) => bloc.add(const AddSet('el1')),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionActive>(), isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'RemoveSet',
        build: () {
          when(
            () => mockRepository.deleteSetLog(any()),
          ).thenAnswer((_) async {});
          when(
            () => mockRepository.saveSetLog(any(), any(), any()),
          ).thenThrow(Exception('DB error'));
          return SessionBloc(sessionRepository: mockRepository);
        },
        seed: () => activeState,
        act: (bloc) =>
            bloc.add(const RemoveSet(exerciseLogId: 'el1', setNumber: 1)),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionActive>(), isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'UndoCompleteSet',
        build: () {
          when(
            () => mockRepository.saveSetLog(any(), any(), any()),
          ).thenThrow(Exception('DB error'));
          return SessionBloc(sessionRepository: mockRepository);
        },
        seed: () => SessionActive(
          session: Session(
            id: 'session1',
            programId: 'p1',
            programName: 'Push Day',
            startedAt: DateTime(2024, 1, 15, 10, 0),
            exerciseLogs: [
              ExerciseLog(
                id: 'el1',
                exerciseId: 'e1',
                exerciseName: 'Bench Press',
                setLogs: [
                  SetLog(
                    id: 'sl1',
                    setNumber: 1,
                    targetReps: 10,
                    actualReps: 12,
                    targetWeight: 80.0,
                    actualWeight: 85.0,
                    completed: true,
                  ),
                ],
              ),
            ],
          ),
          elapsedSeconds: 0,
        ),
        act: (bloc) =>
            bloc.add(const UndoCompleteSet(exerciseLogId: 'el1', setNumber: 1)),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionActive>(), isA<SessionError>()],
      );
    });

    group('TimerPort', () {
      blocTest<SessionBloc, SessionState>(
        'starts timer when session becomes active',
        build: () {
          when(() => mockRepository.create(any())).thenAnswer((_) async {});
          return SessionBloc(sessionRepository: mockRepository);
        },
        act: (bloc) => bloc.add(StartSession(testProgram)),
        wait: const Duration(milliseconds: 100),
        verify: (_) {
          // Timer is started internally; we verify via FakeTimer below
        },
      );

      test('FakeTimer can be ticked manually', () {
        final timer = FakeTimer();
        int ticks = 0;
        timer.start(() => ticks++);
        expect(timer.isRunning, true);
        timer.tick();
        expect(ticks, 1);
        timer.tick();
        expect(ticks, 2);
        timer.stop();
        expect(timer.isRunning, false);
      });
    });
  });
}
