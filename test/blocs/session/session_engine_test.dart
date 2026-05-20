import 'package:ardor/blocs/session/session_engine.dart';
import 'package:ardor/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = SessionEngine();

  final baseSet1 = SetLog(
    id: 's1',
    setNumber: 1,
    targetReps: 10,
    actualReps: 10,
    targetWeight: 80.0,
    actualWeight: 80.0,
    completed: false,
  );
  final baseSet2 = SetLog(
    id: 's2',
    setNumber: 2,
    targetReps: 10,
    actualReps: 10,
    targetWeight: 80.0,
    actualWeight: 80.0,
    completed: false,
  );
  final baseSet3 = SetLog(
    id: 's3',
    setNumber: 3,
    targetReps: 10,
    actualReps: 10,
    targetWeight: 80.0,
    actualWeight: 80.0,
    completed: false,
  );

  final baseExerciseLog = ExerciseLog(
    id: 'el1',
    exerciseId: 'e1',
    exerciseName: 'Bench Press',
    setLogs: [baseSet1, baseSet2, baseSet3],
  );

  final baseSession = Session(
    id: 'session1',
    programId: 'p1',
    programName: 'Push Day',
    startedAt: DateTime(2024, 1, 15, 10, 0),
    exerciseLogs: [baseExerciseLog],
  );

  group('SessionEngine', () {
    group('completeSet', () {
      test(
        'marks the specified set as completed with actual reps and weight',
        () {
          final result = engine.completeSet(
            baseSession,
            'el1',
            2,
            actualReps: 12,
            actualWeight: 85.0,
          );

          final sets = result.exerciseLogs.first.setLogs;
          expect(sets[0].completed, false);
          expect(sets[1].completed, true);
          expect(sets[1].actualReps, 12);
          expect(sets[1].actualWeight, 85.0);
          expect(sets[2].completed, false);
        },
      );

      test('returns unchanged session when exerciseLogId is not found', () {
        final result = engine.completeSet(
          baseSession,
          'nonexistent',
          1,
          actualReps: 12,
          actualWeight: 85.0,
        );
        expect(result, equals(baseSession));
      });

      test('returns unchanged session when setNumber is not found', () {
        final result = engine.completeSet(
          baseSession,
          'el1',
          99,
          actualReps: 12,
          actualWeight: 85.0,
        );
        expect(result, equals(baseSession));
      });
    });

    group('undoCompleteSet', () {
      test('reverts completed flag to false', () {
        final completedSession = engine.completeSet(
          baseSession,
          'el1',
          2,
          actualReps: 12,
          actualWeight: 85.0,
        );
        final result = engine.undoCompleteSet(completedSession, 'el1', 2);

        final sets = result.exerciseLogs.first.setLogs;
        expect(sets[1].completed, false);
      });

      test('returns unchanged session when exerciseLogId is not found', () {
        final result = engine.undoCompleteSet(baseSession, 'nonexistent', 1);
        expect(result, equals(baseSession));
      });
    });

    group('updateSetLog', () {
      test('replaces the set log matched by setNumber', () {
        final updatedSet = baseSet2.copyWith(
          actualReps: 15,
          actualWeight: 90.0,
        );
        final result = engine.updateSetLog(baseSession, 'el1', updatedSet);

        final sets = result.exerciseLogs.first.setLogs;
        expect(sets[1].actualReps, 15);
        expect(sets[1].actualWeight, 90.0);
        expect(sets[0], equals(baseSet1));
        expect(sets[2], equals(baseSet3));
      });

      test('returns unchanged session when exerciseLogId is not found', () {
        final result = engine.updateSetLog(
          baseSession,
          'nonexistent',
          baseSet2,
        );
        expect(result, equals(baseSession));
      });
    });

    group('addSet', () {
      test('appends the new set log to the matching exercise log', () {
        final newSet = SetLog(
          id: 's4',
          setNumber: 4,
          targetReps: 10,
          actualReps: 10,
          targetWeight: 80.0,
          actualWeight: 80.0,
          completed: false,
        );
        final result = engine.addSet(baseSession, 'el1', newSet);

        final sets = result.exerciseLogs.first.setLogs;
        expect(sets.length, 4);
        expect(sets.last, equals(newSet));
      });

      test('returns unchanged session when exerciseLogId is not found', () {
        final newSet = baseSet1.copyWith(id: 's4', setNumber: 4);
        final result = engine.addSet(baseSession, 'nonexistent', newSet);
        expect(result, equals(baseSession));
      });
    });

    group('removeSet', () {
      test('removes the set and renumbers remaining sets', () {
        final result = engine.removeSet(baseSession, 'el1', 2);

        final sets = result.exerciseLogs.first.setLogs;
        expect(sets.length, 2);
        expect(sets[0].setNumber, 1);
        expect(sets[1].setNumber, 2);
        expect(sets[0].id, 's1');
        expect(sets[1].id, 's3');
      });

      test('keeps at least one set', () {
        final singleSetSession = baseSession.copyWith(
          exerciseLogs: [
            baseExerciseLog.copyWith(setLogs: [baseSet1]),
          ],
        );
        final result = engine.removeSet(singleSetSession, 'el1', 1);

        final sets = result.exerciseLogs.first.setLogs;
        expect(sets.length, 1);
        expect(sets[0].setNumber, 1);
      });

      test('returns unchanged session when exerciseLogId is not found', () {
        final result = engine.removeSet(baseSession, 'nonexistent', 1);
        expect(result, equals(baseSession));
      });
    });
  });
}
