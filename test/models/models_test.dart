import 'package:flutter_test/flutter_test.dart';
import 'package:ardor/models/models.dart';

void main() {
  group('Exercise', () {
    test('fromJson creates correct instance', () {
      final json = {
        'id': 'ex1',
        'name': 'Bench Press',
        'sets': [
          {'id': 'set1', 'reps': 10, 'weight': 100.0},
          {'id': 'set2', 'reps': 10, 'weight': 100.0},
          {'id': 'set3', 'reps': 10, 'weight': 100.0},
        ],
      };

      final exercise = Exercise.fromJson(json);

      expect(exercise.id, 'ex1');
      expect(exercise.name, 'Bench Press');
      expect(exercise.sets.length, 3);
      expect(exercise.sets.first.reps, 10);
      expect(exercise.sets.first.weight, 100.0);
    });

    test('toJson produces correct map', () {
      const exercise = Exercise(
        id: 'ex1',
        name: 'Squat',
        sets: [
          ExerciseSet(id: 'set1', reps: 8, weight: 80.0),
          ExerciseSet(id: 'set2', reps: 8, weight: 80.0),
          ExerciseSet(id: 'set3', reps: 8, weight: 80.0),
          ExerciseSet(id: 'set4', reps: 8, weight: 80.0),
        ],
      );

      final json = exercise.toJson();

      expect(json['id'], 'ex1');
      expect(json['name'], 'Squat');
      expect((json['sets'] as List).length, 4);
      expect(json['sets'][0]['reps'], 8);
      expect(json['sets'][0]['weight'], 80.0);
    });

    test('roundtrip preserves data', () {
      const original = Exercise(
        id: 'ex1',
        name: 'Deadlift',
        sets: [
          ExerciseSet(id: 'set1', reps: 5, weight: 120.0),
          ExerciseSet(id: 'set2', reps: 5, weight: 120.0),
          ExerciseSet(id: 'set3', reps: 5, weight: 120.0),
          ExerciseSet(id: 'set4', reps: 5, weight: 120.0),
          ExerciseSet(id: 'set5', reps: 5, weight: 120.0),
        ],
      );

      final restored = Exercise.fromJson(original.toJson());

      expect(restored, original);
    });

    test('null targetWeight handled correctly', () {
      final json = {
        'id': 'ex1',
        'name': 'Pull-up',
        'sets': [
          {'id': 'set1', 'reps': 12, 'weight': null},
          {'id': 'set2', 'reps': 12, 'weight': null},
          {'id': 'set3', 'reps': 12, 'weight': null},
        ],
      };

      final exercise = Exercise.fromJson(json);

      expect(exercise.sets.first.weight, null);
      expect(exercise.toJson()['sets'][0]['weight'], null);
    });
  });

  group('Program', () {
    test('totalSets sums all exercise sets', () {
      final program = Program(
        id: 'p1',
        name: 'Push Day',
        exercises: const [
          Exercise(
            id: 'e1',
            name: 'Bench',
            sets: [
              ExerciseSet(id: 's1', reps: 10),
              ExerciseSet(id: 's2', reps: 10),
              ExerciseSet(id: 's3', reps: 10),
            ],
          ),
          Exercise(
            id: 'e2',
            name: 'OHP',
            sets: [
              ExerciseSet(id: 's4', reps: 8),
              ExerciseSet(id: 's5', reps: 8),
              ExerciseSet(id: 's6', reps: 8),
              ExerciseSet(id: 's7', reps: 8),
            ],
          ),
        ],
        createdAt: DateTime.now(),
      );

      expect(program.totalSets, 7);
    });

    test('roundtrip preserves data', () {
      final original = Program(
        id: 'p1',
        name: 'Pull Day',
        exercises: const [
          Exercise(
            id: 'e1',
            name: 'Row',
            sets: [
              ExerciseSet(id: 's1', reps: 10, weight: 60.0),
              ExerciseSet(id: 's2', reps: 10, weight: 60.0),
              ExerciseSet(id: 's3', reps: 10, weight: 60.0),
              ExerciseSet(id: 's4', reps: 10, weight: 60.0),
            ],
          ),
        ],
        createdAt: DateTime(2024, 1, 15, 10, 30),
      );

      final restored = Program.fromJson(original.toJson());

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.exercises.length, 1);
      expect(restored.createdAt, original.createdAt);
    });
  });

  group('SetLog', () {
    test('roundtrip preserves data', () {
      const original = SetLog(
        id: 's1',
        setNumber: 1,
        targetReps: 10,
        actualReps: 10,
        targetWeight: 100.0,
        actualWeight: 102.5,
        completed: true,
        actualRestSeconds: 85,
      );

      final restored = SetLog.fromJson(original.toJson());

      expect(restored, original);
    });
  });

  group('ExerciseLog', () {
    test('completedSets counts only completed sets', () {
      const log = ExerciseLog(
        id: 'el1',
        exerciseId: 'e1',
        exerciseName: 'Bench',
        setLogs: [
          SetLog(
            id: 's1',
            setNumber: 1,
            targetReps: 10,
            actualReps: 10,
            targetWeight: 80,
            actualWeight: 80,
            completed: true,
          ),
          SetLog(
            id: 's2',
            setNumber: 2,
            targetReps: 10,
            actualReps: 8,
            targetWeight: 80,
            actualWeight: 80,
            completed: true,
          ),
          SetLog(
            id: 's3',
            setNumber: 3,
            targetReps: 10,
            actualReps: 0,
            targetWeight: 80,
            actualWeight: 0,
            completed: false,
          ),
        ],
      );

      expect(log.completedSets, 2);
    });

    test('volume calculates correctly', () {
      const log = ExerciseLog(
        id: 'el1',
        exerciseId: 'e1',
        exerciseName: 'Squat',
        setLogs: [
          SetLog(
            id: 's1',
            setNumber: 1,
            targetReps: 5,
            actualReps: 5,
            targetWeight: 100,
            actualWeight: 100,
            completed: true,
          ),
          SetLog(
            id: 's2',
            setNumber: 2,
            targetReps: 5,
            actualReps: 5,
            targetWeight: 100,
            actualWeight: 105,
            completed: true,
          ),
        ],
      );

      // 100*5 + 105*5 = 500 + 525 = 1025
      expect(log.volume, 1025.0);
    });
  });

  group('Session', () {
    test('duration calculates correctly', () {
      final start = DateTime(2024, 1, 15, 10, 0);
      final end = DateTime(2024, 1, 15, 10, 45);

      final session = Session(
        id: 's1',
        programId: 'p1',
        programName: 'Test Program',
        startedAt: start,
        completedAt: end,
        exerciseLogs: const [],
      );

      expect(session.duration.inMinutes, 45);
    });

    test('isCompleted returns correct value', () {
      final sessionWithCompletion = Session(
        id: 's1',
        programId: 'p1',
        programName: 'Test',
        startedAt: DateTime.now(),
        completedAt: DateTime.now(),
        exerciseLogs: const [],
      );

      final sessionWithoutCompletion = Session(
        id: 's2',
        programId: 'p1',
        programName: 'Test',
        startedAt: DateTime.now(),
        exerciseLogs: const [],
      );

      expect(sessionWithCompletion.isCompleted, true);
      expect(sessionWithoutCompletion.isCompleted, false);
    });

    test('totalSets sums completed sets from all exercises', () {
      final session = Session(
        id: 's1',
        programId: 'p1',
        programName: 'Test',
        startedAt: DateTime(2024, 1, 1),
        exerciseLogs: [
          ExerciseLog(
            id: 'el1',
            exerciseId: 'e1',
            exerciseName: 'Bench',
            setLogs: [
              SetLog(
                id: 's1',
                setNumber: 1,
                targetReps: 10,
                actualReps: 10,
                targetWeight: 80,
                actualWeight: 80,
                completed: true,
              ),
              SetLog(
                id: 's2',
                setNumber: 2,
                targetReps: 10,
                actualReps: 10,
                targetWeight: 80,
                actualWeight: 80,
                completed: true,
              ),
            ],
          ),
          ExerciseLog(
            id: 'el2',
            exerciseId: 'e2',
            exerciseName: 'Squat',
            setLogs: [
              SetLog(
                id: 's3',
                setNumber: 1,
                targetReps: 5,
                actualReps: 5,
                targetWeight: 100,
                actualWeight: 100,
                completed: true,
              ),
            ],
          ),
        ],
      );

      expect(session.totalSets, 3);
    });
  });
}
