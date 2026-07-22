import 'package:ardor/blocs/session/session_factory.dart';
import 'package:ardor/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const factory_ = SessionFactory();

  final testProgram = Program(
    id: 'p1',
    name: 'Push Day',
    exercises: const [
      Exercise(
        id: 'e1',
        name: 'Bench Press',
        sets: [
          ExerciseSet(id: 'es1', reps: 10, weight: 80.0),
          ExerciseSet(id: 'es2', reps: 10, weight: 80.0),
        ],
      ),
      Exercise(
        id: 'e2',
        name: 'OHP',
        sets: [ExerciseSet(id: 'es3', reps: 8, weight: 40.0)],
      ),
    ],
    createdAt: DateTime(2024, 1, 15),
  );

  group('SessionFactory', () {
    test('creates session with correct top-level fields', () {
      int idCounter = 0;
      String generateId() => 'id_${idCounter++}';

      final session = factory_.createFromProgram(
        program: testProgram,
        sessionId: 'session1',
        generateId: generateId,
        defaultRestDurationSeconds: 90,
      );

      expect(session.id, 'session1');
      expect(session.programId, 'p1');
      expect(session.programName, 'Push Day');
      expect(session.exerciseLogs.length, 2);
    });

    test('creates exercise logs with correct IDs and names', () {
      int idCounter = 0;
      String generateId() => 'id_${idCounter++}';

      final session = factory_.createFromProgram(
        program: testProgram,
        sessionId: 'session1',
        generateId: generateId,
        defaultRestDurationSeconds: 90,
      );

      final benchLog = session.exerciseLogs[0];
      expect(benchLog.exerciseId, 'e1');
      expect(benchLog.exerciseName, 'Bench Press');
      expect(benchLog.setLogs.length, 2);
      expect(benchLog.restDurationSeconds, 90);

      final ohpLog = session.exerciseLogs[1];
      expect(ohpLog.exerciseId, 'e2');
      expect(ohpLog.exerciseName, 'OHP');
      expect(ohpLog.setLogs.length, 1);
    });

    test(
      'creates set logs with correct numbering and target/actual values',
      () {
        int idCounter = 0;
        String generateId() => 'id_${idCounter++}';

        final session = factory_.createFromProgram(
          program: testProgram,
          sessionId: 'session1',
          generateId: generateId,
          defaultRestDurationSeconds: 90,
        );

        final benchSets = session.exerciseLogs[0].setLogs;
        expect(benchSets[0].setNumber, 1);
        expect(benchSets[0].targetReps, 10);
        expect(benchSets[0].actualReps, 10);
        expect(benchSets[0].targetWeight, 80.0);
        expect(benchSets[0].actualWeight, 80.0);
        expect(benchSets[0].completed, false);

        expect(benchSets[1].setNumber, 2);
        expect(benchSets[1].targetReps, 10);
        expect(benchSets[1].targetWeight, 80.0);

        final ohpSets = session.exerciseLogs[1].setLogs;
        expect(ohpSets[0].setNumber, 1);
        expect(ohpSets[0].targetReps, 8);
        expect(ohpSets[0].targetWeight, 40.0);
      },
    );

    test('handles exercises without weight', () {
      final program = Program(
        id: 'p2',
        name: 'Bodyweight',
        exercises: const [
          Exercise(
            id: 'e3',
            name: 'Push-ups',
            sets: [ExerciseSet(id: 'es4', reps: 15)],
          ),
        ],
        createdAt: DateTime(2024, 1, 15),
      );

      int idCounter = 0;
      String generateId() => 'id_${idCounter++}';

      final session = factory_.createFromProgram(
        program: program,
        sessionId: 'session2',
        generateId: generateId,
        defaultRestDurationSeconds: 90,
      );

      final setLog = session.exerciseLogs.first.setLogs.first;
      expect(setLog.targetWeight, 0.0);
      expect(setLog.actualWeight, 0.0);
    });
  });
}
