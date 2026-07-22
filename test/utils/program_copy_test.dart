import 'package:flutter_test/flutter_test.dart';

import 'package:ardor/models/models.dart';
import 'package:ardor/utils/program_copy.dart';

void main() {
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
        sets: [
          ExerciseSet(id: 's1', reps: 8, weight: 80.0),
          ExerciseSet(id: 's2', reps: 8, weight: 80.0),
        ],
      ),
      Exercise(
        id: 'e2',
        name: 'Overhead Press',
        sets: [ExerciseSet(id: 's3', reps: 12)],
      ),
    ],
  );

  group('buildProgramCopy', () {
    test('names the copy "{original} (copy)"', () {
      final copy = buildProgramCopy(source);

      expect(copy.name, 'Push Day (copy)');
    });

    test('gives the Program and every Exercise and ExerciseSet a new id', () {
      final copy = buildProgramCopy(source);

      expect(copy.id, isNot(source.id));

      final sourceExerciseIds = source.exercises.map((e) => e.id).toSet();
      final sourceSetIds = source.exercises
          .expand((e) => e.sets)
          .map((s) => s.id)
          .toSet();

      for (final exercise in copy.exercises) {
        expect(sourceExerciseIds, isNot(contains(exercise.id)));
        for (final set in exercise.sets) {
          expect(sourceSetIds, isNot(contains(set.id)));
        }
      }

      // New ids are distinct within the copy, not just different from the source.
      final copyIds = {
        copy.id,
        ...copy.exercises.map((e) => e.id),
        ...copy.exercises.expand((e) => e.sets).map((s) => s.id),
      };
      expect(copyIds, hasLength(1 + 2 + 3));
    });

    test('keeps the full template: order, names, sets, and Rest Timer defaults',
        () {
      final copy = buildProgramCopy(source);

      expect(copy.exercises, hasLength(2));

      final bench = copy.exercises[0];
      expect(bench.name, 'Bench Press');
      expect(bench.restDurationSeconds, 120);
      expect(bench.usesDefaultRestDuration, isFalse);
      expect(bench.sets, hasLength(2));
      expect(bench.sets[0].reps, 8);
      expect(bench.sets[0].weight, 80.0);
      expect(bench.sets[1].reps, 8);
      expect(bench.sets[1].weight, 80.0);

      final ohp = copy.exercises[1];
      expect(ohp.name, 'Overhead Press');
      expect(ohp.restDurationSeconds, 90);
      expect(ohp.usesDefaultRestDuration, isTrue);
      expect(ohp.sets, hasLength(1));
      expect(ohp.sets[0].reps, 12);
      expect(ohp.sets[0].weight, isNull);
    });

    test('stamps the copy with its own creation time', () {
      final before = DateTime.now();
      final copy = buildProgramCopy(source);
      final after = DateTime.now();

      expect(copy.createdAt, isNot(source.createdAt));
      expect(
        copy.createdAt.isBefore(before) || copy.createdAt.isAfter(after),
        isFalse,
      );
    });

    test('leaves the source Program unchanged', () {
      buildProgramCopy(source);

      expect(source.name, 'Push Day');
      expect(source.exercises.map((e) => e.id), ['e1', 'e2']);
      expect(
        source.exercises.expand((e) => e.sets).map((s) => s.id),
        ['s1', 's2', 's3'],
      );
    });

    test('copies a Program with zero Exercises', () {
      final empty = Program(
        id: 'p-empty',
        name: 'Empty',
        exercises: const [],
        createdAt: DateTime(2026, 1, 1),
      );

      final copy = buildProgramCopy(empty);

      expect(copy.name, 'Empty (copy)');
      expect(copy.id, isNot(empty.id));
      expect(copy.exercises, isEmpty);
    });
  });
}
