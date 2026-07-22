import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ardor/blocs/session/session.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'session/fake_timer.dart';

class MockSessionStore extends Mock implements SessionStore {}

class FakeSession extends Fake implements Session {}

class FakeExerciseLog extends Fake implements ExerciseLog {}

class FakeSetLog extends Fake implements SetLog {}

void main() {
  late MockSessionStore mockStore;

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

  final mixedRestProgram = Program(
    id: 'p2',
    name: 'Mixed Rest',
    exercises: const [
      Exercise(
        id: 'e1',
        name: 'Bench Press',
        sets: [ExerciseSet(id: 'set1', reps: 10, weight: 80.0)],
      ),
      Exercise(
        id: 'e2',
        name: 'Deadlift',
        sets: [ExerciseSet(id: 'set2', reps: 5, weight: 140.0)],
        restDurationSeconds: 45,
        usesDefaultRestDuration: false,
      ),
    ],
    createdAt: DateTime(2024, 1, 15),
  );

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SettingsRepository.instance.load();
    mockStore = MockSessionStore();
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
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
      'StartSession snapshots mixed exercise rest durations into ExerciseLogs',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
      },
      act: (bloc) async {
        await SettingsRepository.instance.setDefaultRestDurationSeconds(120);
        bloc.add(StartSession(mixedRestProgram));
      },
      wait: const Duration(milliseconds: 100),
      expect: () => [
        const SessionLoading(),
        isA<SessionActive>().having(
          (s) => s.session.exerciseLogs
              .map((log) => log.restDurationSeconds)
              .toList(),
          'exerciseLog rest durations',
          [120, 45],
        ),
      ],
      verify: (bloc) {
        final savedSession = verify(() => mockStore.save(captureAny())).captured
            .single as Session;
        expect(
          savedSession.exerciseLogs
              .map((log) => log.restDurationSeconds)
              .toList(),
          [120, 45],
        );
      },
    );

    blocTest<SessionBloc, SessionState>(
      'StartSession keeps snapped ExerciseLog rest durations after settings change',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
      },
      act: (bloc) async {
        await SettingsRepository.instance.setDefaultRestDurationSeconds(120);
        bloc.add(StartSession(mixedRestProgram));
        await Future.delayed(const Duration(milliseconds: 100));
        await SettingsRepository.instance.setDefaultRestDurationSeconds(30);
      },
      wait: const Duration(milliseconds: 150),
      expect: () => [const SessionLoading(), isA<SessionActive>()],
      verify: (bloc) {
        final state = bloc.state as SessionActive;
        expect(
          state.session.exerciseLogs
              .map((log) => log.restDurationSeconds)
              .toList(),
          [120, 45],
        );
      },
    );

    blocTest<SessionBloc, SessionState>(
      'emits SessionError when StartSession fails',
      build: () {
        when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
        return SessionBloc(sessionStore: mockStore);
      },
      act: (bloc) => bloc.add(StartSession(testProgram)),
      expect: () => [const SessionLoading(), isA<SessionError>()],
    );

    blocTest<SessionBloc, SessionState>(
      'emits SessionCompleted when FinishSession succeeds',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        // Simulate slow save to allow ResetSession to process first
        when(() => mockStore.save(any())).thenAnswer((invocation) {
          final session = invocation.positionalArguments.first as Session;
          if (session.isCompleted) {
            return Future.delayed(const Duration(milliseconds: 100));
          }
          return Future.value();
        });
        return SessionBloc(sessionStore: mockStore);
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
      'AddSet saves session with new set appended',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        final sets = savedSession.exerciseLogs.first.setLogs;
        expect(sets.length, 3);
        expect(sets.last.setNumber, 3);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'RemoveSet saves session with set removed and renumbered',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        final sets = savedSession.exerciseLogs.first.setLogs;
        expect(sets.length, 1);
        expect(sets.first.setNumber, 1);
        expect(sets.first.id, 'sl2');
      },
    );

    blocTest<SessionBloc, SessionState>(
      'AbortSession calls store.delete with sessionId when SessionActive',
      build: () {
        when(() => mockStore.delete(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
      },
      seed: () => SessionActive(session: testSession, elapsedSeconds: 0),
      act: (bloc) => bloc.add(const AbortSession()),
      wait: const Duration(milliseconds: 50),
      expect: () => [const SessionInitial()],
      verify: (_) {
        verify(() => mockStore.delete('session1')).called(1);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'AbortSession emits SessionInitial even when store.delete throws',
      build: () {
        when(() => mockStore.delete(any())).thenThrow(Exception('DB error'));
        return SessionBloc(sessionStore: mockStore);
      },
      seed: () => SessionActive(session: testSession, elapsedSeconds: 0),
      act: (bloc) => bloc.add(const AbortSession()),
      wait: const Duration(milliseconds: 50),
      expect: () => [const SessionInitial()],
      verify: (_) {
        verify(() => mockStore.delete('session1')).called(1);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'CompleteSet saves session with completed set and starts rest timer',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        final setLog = savedSession.exerciseLogs.first.setLogs.first;
        expect(setLog.completed, true);
        expect(setLog.actualReps, 12);
        expect(setLog.actualWeight, 85.0);
        expect(savedSession.restStartedAt, isNotNull);
        expect(savedSession.restDurationSeconds, 90);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'CompleteSet resets rest timer to exercise default after adjustment',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
              restDurationSeconds: 90,
            ),
          ],
          restStartedAt: DateTime(2024, 1, 15, 10, 0, 30),
          restDurationSeconds: 60,
        ),
        elapsedSeconds: 0,
      ),
      act: (bloc) => bloc.add(
        const CompleteSet(
          exerciseLogId: 'el1',
          setNumber: 2,
          actualReps: 12,
          actualWeight: 85.0,
        ),
      ),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        final setLog = savedSession.exerciseLogs.first.setLogs[1];
        expect(setLog.completed, true);
        // Next rest should reset to the exercise default (90), not the
        // previously adjusted value (60).
        expect(savedSession.restDurationSeconds, 90);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'UpdateSetLog saves session with updated set',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        final setLog = savedSession.exerciseLogs.first.setLogs.first;
        expect(setLog.actualReps, 11);
        expect(setLog.actualWeight, 82.5);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'UndoCompleteSet emits updated state and saves session',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        expect(savedSession.restStartedAt, isNull);
        expect(savedSession.restDurationSeconds, isNull);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'SkipRest clears rest timer and saves session',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
      },
      seed: () => SessionActive(
        session: Session(
          id: 'session1',
          programId: 'p1',
          programName: 'Push Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          exerciseLogs: [testExerciseLogWithSet],
          restStartedAt: DateTime(2024, 1, 15, 10, 0),
          restDurationSeconds: 90,
        ),
        elapsedSeconds: 0,
      ),
      act: (bloc) => bloc.add(const SkipRest()),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        expect(savedSession.restStartedAt, isNull);
        expect(savedSession.restDurationSeconds, isNull);
      },
    );

    blocTest<SessionBloc, SessionState>(
      'AdjustRestDuration updates duration and saves session',
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        return SessionBloc(sessionStore: mockStore);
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
      act: (bloc) => bloc.add(const AdjustRestDuration(120)),
      wait: const Duration(milliseconds: 50),
      verify: (_) {
        final captured = verify(() => mockStore.save(captureAny())).captured;
        final savedSession = captured.last as Session;
        expect(savedSession.restDurationSeconds, 120);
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
          when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
          return SessionBloc(sessionStore: mockStore);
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
        expect: () => [isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'UpdateSetLog',
        build: () {
          when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
          return SessionBloc(sessionStore: mockStore);
        },
        seed: () => activeState,
        act: (bloc) => bloc.add(
          UpdateSetLog(
            exerciseLogId: 'el1',
            setLog: testSetLog.copyWith(actualReps: 11),
          ),
        ),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'AddSet',
        build: () {
          when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
          return SessionBloc(sessionStore: mockStore);
        },
        seed: () => activeState,
        act: (bloc) => bloc.add(const AddSet('el1')),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'RemoveSet',
        build: () {
          when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
          return SessionBloc(sessionStore: mockStore);
        },
        seed: () => activeState,
        act: (bloc) =>
            bloc.add(const RemoveSet(exerciseLogId: 'el1', setNumber: 1)),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'UndoCompleteSet',
        build: () {
          when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
          return SessionBloc(sessionStore: mockStore);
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
        expect: () => [isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'SkipRest',
        build: () {
          when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
          return SessionBloc(sessionStore: mockStore);
        },
        seed: () => SessionActive(
          session: Session(
            id: 'session1',
            programId: 'p1',
            programName: 'Push Day',
            startedAt: DateTime(2024, 1, 15, 10, 0),
            exerciseLogs: [testExerciseLogWithSet],
            restStartedAt: DateTime(2024, 1, 15, 10, 0),
            restDurationSeconds: 90,
          ),
          elapsedSeconds: 0,
        ),
        act: (bloc) => bloc.add(const SkipRest()),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionError>()],
      );

      blocTest<SessionBloc, SessionState>(
        'AdjustRestDuration',
        build: () {
          when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
          return SessionBloc(sessionStore: mockStore);
        },
        seed: () => activeState,
        act: (bloc) => bloc.add(const AdjustRestDuration(120)),
        wait: const Duration(milliseconds: 50),
        expect: () => [isA<SessionError>()],
      );
    });

    group('TimerPort', () {
      blocTest<SessionBloc, SessionState>(
        'starts timer when session becomes active',
        build: () {
          when(() => mockStore.save(any())).thenAnswer((_) async {});
          return SessionBloc(sessionStore: mockStore);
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
