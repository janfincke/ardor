import '../../models/models.dart';
import '../../repositories/settings_repository.dart';

/// Constructs a [Session] from a [Program].
///
/// ID generation is injected via [generateId] so this module stays pure.
class SessionFactory {
  const SessionFactory();

  /// Creates a fresh [Session] with [ExerciseLog]s and [SetLog]s populated
  /// from the program's exercises.
  Session createFromProgram({
    required Program program,
    required String sessionId,
    required String Function() generateId,
  }) {
    final globalDefault =
        SettingsRepository.instance.defaultRestDurationSeconds;
    final exerciseLogs = program.exercises.map((exercise) {
      int setNumber = 1;
      final setLogs = exercise.sets.map((set) {
        return SetLog(
          id: generateId(),
          setNumber: setNumber++,
          targetReps: set.reps,
          actualReps: set.reps,
          targetWeight: set.weight ?? 0,
          actualWeight: set.weight ?? 0,
          completed: false,
        );
      }).toList();

      return ExerciseLog(
        id: generateId(),
        exerciseId: exercise.id,
        exerciseName: exercise.name,
        setLogs: setLogs,
        restDurationSeconds: exercise.resolveRestDurationSeconds(globalDefault),
      );
    }).toList();

    return Session(
      id: sessionId,
      programId: program.id,
      programName: program.name,
      startedAt: DateTime.now(),
      exerciseLogs: exerciseLogs,
    );
  }
}
