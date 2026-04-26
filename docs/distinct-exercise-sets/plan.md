# Plan

## Task 1: Add `ExerciseSet` model and update `Exercise` model

**Context**: Replaces global targets with distinct sets. Handles JSON backward compatibility.
**Acceptance Criteria**:

- `ExerciseSet` model exists with `id`, `reps` (int), and `weight` (double, nullable).
- `Exercise` model drops `targetSets`, `targetReps`, `targetWeight` and uses `List<ExerciseSet> sets`.
- `Exercise.fromJson` maps `sets` or falls back to generating `sets` from old `targetSets`/`targetReps`/`targetWeight`.
- `ExerciseLog` drops `targetSets`, `targetReps`, `targetWeight`.
- Update `SessionBloc` so session initialization maps `Exercise.sets` into `SetLog`s directly.

**Verify**:

- Compile codebase and fix immediate syntax errors in tests/blocs.

## Task 2: Update UI for Program Editor

**Context**: Users need to add/edit/remove individual sets within `_AddExerciseSheet` and view them.
**Acceptance Criteria**:

- `_AddExerciseSheet` shows a list of sets instead of 3 inputs for uniform targets.
- Users can add a new set, edit reps/weight per set, and remove sets.
- `_ExerciseEditorTile` and `_ExerciseListTile` show total sets count or summary instead of uniform target string.

**Verify**:

- Run the app, create a new program, add an exercise with 2 distinct sets (e.g., Set 1: 10 reps @ 50kg, Set 2: 8 reps @ 55kg). Save program.

## Task 3: Update History and Home Screens

**Context**: Remove references to old target fields in views.
**Acceptance Criteria**:

- `home_screen.dart`, `history_detail_screen.dart`, and `program_detail_screen.dart` use `sets.length` instead of `targetSets`.

**Verify**:

- View saved program on home screen and verify it displays properly.
- Complete a session and view history detail screen without errors.

## Task 4: Clean up Repository & Database

**Context**: Ensure `SetLog` respects specific set targets from `ExerciseLog` and DB continues to work.
**Acceptance Criteria**:

- Ensure `SessionRepository` and DB helpers don't fail due to missing fields.
- Ensure `SetLog` initialization correctly grabs the targets from `ExerciseSet`. (Mostly handled in Task 1, but confirm DB writes/reads work).

**Verify**:

- Complete a workout session. Verify the `SetLog` rows in the database reflect the distinct weights/reps planned. Reload app to check persistent state.
