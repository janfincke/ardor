# Always Show Exercises - Implementation Plan

## Task 1: Update SessionEvent

**File:** `lib/blocs/session/session_event.dart`

Remove expand/collapse event classes:

- Delete `ExpandExercise` class
- Delete `CollapseExercise` class

**Acceptance Criteria:**

- File has no references to `ExpandExercise` or `CollapseExercise`
- `flutter analyze` passes

**Verify:** `flutter analyze lib/blocs/session/session_event.dart`

---

## Task 2: Update SessionState

**File:** `lib/blocs/session/session_state.dart`

Remove expand tracking from active state:

- Remove `expandedExerciseIds` field from `SessionActive`
- Remove `expandedExerciseIds` from `copyWith` method
- Update `props` to exclude `expandedExerciseIds`

**Acceptance Criteria:**

- `SessionActive` only has `session` and `elapsedSeconds` fields
- `flutter analyze` passes

**Verify:** `flutter analyze lib/blocs/session/session_state.dart`

---

## Task 3: Update SessionBloc

**File:** `lib/blocs/session/session_bloc.dart`

Clean up handlers and state updates:

- Remove `on<ExpandExercise>` and `on<CollapseExercise>` from constructor
- Delete `_onExpandExercise` and `_onCollapseExercise` methods
- Remove `expandedExerciseIds` initialization in `_onStartSession` (just emit `SessionActive` without it)
- Remove `expandedExerciseIds: {}` in `_onLoadSession`
- Remove all `expandedIds` logic in `_onUpdateSetLog`, `_onCompleteSet`, `_onUndoCompleteSet`

**Acceptance Criteria:**

- All `expandedExerciseIds` references removed from bloc
- Bloc still starts sessions and completes sets correctly
- `flutter analyze` passes

**Verify:** `flutter test test/blocs/session_bloc_test.dart`

---

## Task 4: Update ActiveSessionScreen

**File:** `lib/screens/active_session_screen.dart`

Replace expansion UI with always-visible cards:

- Rename `_ExerciseExpansionTile` to `_ExerciseCard`
- Remove `isExpanded` and `onToggle` parameters
- Replace `ExpansionTile` with `Card` + `Column`
- Remove `initiallyExpanded` and `onExpansionChanged` from usage
- Update `ListView.builder` itemBuilder to not pass expand state

**Acceptance Criteria:**

- Exercises render with sets always visible
- No expand/collapse chevron appears
- Completing sets still works
- `flutter analyze` passes

**Verify:** `flutter analyze lib/screens/active_session_screen.dart`

---

## Task 5: Update Tests

**File:** `test/blocs/session_bloc_test.dart`

Remove/update tests that reference expand behavior:

- Remove test "expands first exercise by default on StartSession"
- Remove test "auto-collapses exercise when all sets complete"
- Update assertions in remaining tests to not check `expandedExerciseIds`

**Acceptance Criteria:**

- All tests pass
- No references to `expandedExerciseIds` in tests

**Verify:** `flutter test`

---

## Dependency Order

1 → 2 → 3 → 4 → 5

Tasks 1-3 must complete before Task 4 (UI depends on bloc state shape). Task 5 runs last.
