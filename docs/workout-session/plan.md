# Plan: Workout Session Navigation Safety

## Problem

User navigates away during workout (back button, system gesture, other routes) → session cancelled without warning. Session data is saved, but user loses progress in active workout view.

## Context

- Session data persists automatically after each set completion
- Session state managed by `SessionBloc` with `SessionActive` state
- `ActiveSessionScreen` uses `context.pop()` on back press
- `SessionInitial` state on bloc reset stops timer and clears memory

## Tasks

### 1. Add confirmation dialog for session exit

**File**: `lib/screens/active_session_screen.dart`

**Acceptance Criteria**:

- Back button shows dialog with options: "Continue Workout", "Finish & Save", "Abandon"
- "Finish & Save" calls `FinishSession` event
- "Abandon" calls `ResetSession` and pops
- System back gesture triggers same dialog
- Dialog respects user intent to finish session

**Verify**: Navigate back mid-workout, see dialog with 3 options.

---

### 2. Add session abort handler to session bloc

**File**: `lib/blocs/session/session_bloc.dart`

**Acceptance Criteria**:

- Add `AbortSession` event that calls `_stopTimer` and `emit(SessionInitial())`
- Existing `ResetSession` event already handles this, but name clarity matters for future use
- Ensure abort doesn't delete persisted session data (only clears bloc state)

**Verify**: Abandon session → session persists in DB but not in active state.

---

### 3. Update router for proper session cleanup on unexpected exit

**File**: `lib/router.dart`

**Acceptance Criteria**:

- Session screen should handle `pop` from outside without data loss
- Consider adding `redirect` callback or widget `WillPopScope` to intercept system back

**Verify**: System back gesture during session → dialog appears.

---

### 4. Add "Abandon Session" button as explicit exit option

**File**: `lib/screens/active_session_screen.dart`

**Acceptance Criteria**:

- Visible "Abandon" button in app bar or as tertiary action
- Triggers same confirmation as back navigation
- Labeled "Abandon" not "Cancel" to be clear about data implications

**Verify**: Explicit abandon button visible and functional.

---

## Dependency Order

1. Task 1 (dialog) - core UX change, blocks other tasks from testing
2. Task 2 (abort handler) - supports task 1
3. Task 3 (router handling) - optional, system back may already be caught by WillPopScope
4. Task 4 (button) - convenience feature, could be combined with task 1

## Notes

- Session already auto-saves set completions, so "abandon" keeps all completed sets
- Consider: should "abandon" mark session as completed automatically? No — let user finish explicitly
- Session summary screen should show partial sessions correctly
