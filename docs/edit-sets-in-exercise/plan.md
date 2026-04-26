# Plan: Edit Sets in Exercise

## Context

User wants to edit sets within exercises already added to a program in `ProgramEditorScreen`.

## Tasks

### 1. Extract exercise sheet into reusable widget

**File:** `lib/screens/program_editor_screen.dart`

**Acceptance Criteria:**

- `_AddExerciseSheet` refactored to accept optional `Exercise?` parameter
- When `exercise` is null → "Add Exercise" title, "Add" button
- When `exercise` is non-null → "Edit Exercise" title, "Save" button
- Returns `Exercise?` via callback instead of adding directly

**Verify:** App builds without errors

---

### 2. Add edit button to exercise tile

**File:** `lib/screens/program_editor_screen.dart`

**Context:** `_ExerciseEditorTile` needs an edit action.

**Changes:**

- Add `Function(Exercise, int) onEdit` callback parameter
- Add edit IconButton in trailing Row
- Pass `onEdit` from parent `_ProgramEditorScreenState`

**Verify:** Edit icon visible on each exercise tile

---

### 3. Wire up edit flow in state

**File:** `lib/screens/program_editor_screen.dart`

**Context:** Parent state must handle edit callback and update local exercise list.

**Changes:**

- Add `_showEditExerciseSheet(Exercise exercise, int index)` method
- When sheet returns updated exercise → `setState` replaces `_exercises[index]`
- Add `VoidCallback? onSave` to sheet widget

**Verify:**

1. Create new program, add exercise "Bench Press" with 3 sets
2. Tap edit on "Bench Press", change first set reps to 15
3. Save, verify set count unchanged but reps updated
4. Save program, reopen → changes persisted
