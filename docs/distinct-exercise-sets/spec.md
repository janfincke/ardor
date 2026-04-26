# Spec

## What

Refactor `Exercise` configuration from uniform sets to distinct sets. Users will be able to define specific reps and weights for each individual set within an exercise, instead of defining a single global `targetSets`, `targetReps`, and `targetWeight` for the entire exercise.

## Requirements

- The `Exercise` model replaces `targetSets`, `targetReps`, and `targetWeight` with a `List<ExerciseSet>`.
- `ExerciseSet` defines `id`, `reps`, and `weight` for a specific planned set.
- Creating/editing a program allows defining distinct sets for an exercise.
- Starting a session initializes `ExerciseLog` and its `SetLog`s based on the list of `ExerciseSet`s instead of uniform targets.
- Database schema (if structured) or JSON structures update to support `ExerciseSet`.
- Backward compatibility: migration path for existing uniform `Exercise` configurations (e.g. converting `targetSets` = 3, `targetReps` = 10 into 3 identical `ExerciseSet` entries).

## Design

1. **Models**:
   - `ExerciseSet`: `{id, reps, weight}`
   - `Exercise`: Remove `targetSets`, `targetReps`, `targetWeight`. Add `List<ExerciseSet> sets`.
   - `ExerciseLog`: Remove global `targetSets`, `targetReps`, `targetWeight`. Keep `List<SetLog>`.
   - `SetLog`: Modify `targetWeight` to be nullable (or just match `ExerciseSet.weight` nullable). `SetLog` target properties are initialized directly from `ExerciseSet`.
2. **Database / Storage**:
   - Update `toJson`/`fromJson` in `Exercise` to read/write `sets`.
   - Handle legacy JSON by generating `sets` from old `targetSets`/`targetReps`/`targetWeight` if `sets` is missing.
3. **UI**:
   - `ProgramEditorScreen` / `AddExerciseSheet`: Show a list of sets where users can add/remove sets and specify reps/weight per set.
   - `ActiveSessionScreen`: No structural change needed for `SetLog` rendering, but `ExerciseLog` initialization respects specific target reps/weight.
   - `ProgramDetailScreen` / `HistoryDetailScreen`: Display total sets or enumerate them concisely.

## Testing Strategy

- Create an exercise with distinct sets (e.g., Set 1: 10 reps @ 50kg, Set 2: 8 reps @ 55kg).
- Verify JSON serialization correctly saves and restores `sets`.
- Verify legacy JSON correctly migrates to distinct sets.
- Start a session and verify `SetLog` initialization matches the distinct planned sets.

## Out of Scope

- Reordering sets via drag-and-drop.
- Copying an entire exercise structure across programs (outside standard editing).
- RPE (Rate of Perceived Exertion) tracking.
