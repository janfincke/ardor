# Undo Set Completion

## Problem

Users cannot undo marking a set as complete during an active session. Once tapped, the checkmark is permanent until session ends.

## Solution

When a set is completed, replace the checkmark with an undo button (or make the checkmark clickable) allowing user to revert the set to incomplete state.

## Behavior

- Tapping completed set's icon toggles back to incomplete
- Re-enables weight/reps text fields for editing
- Updates progress counter (e.g., "2 / 3 sets completed")
- Persists change to database immediately

## UI Changes

- In `_SetRow`, when `setLog.completed` is true:
  - Show icon button (e.g., `Icons.undo` or make checkmark clickable)
  - On tap: dispatch `UndoCompleteSet` event
- Text fields remain disabled visually (greyed) until undone

## Data Changes

- Add `UndoCompleteSet` event to `SessionEvent`
- Add `UndoCompleteSet` handler to `SessionBloc`
- Handler: set `completed = false` on target set, re-expand exercise if it was auto-collapsed

## Persistence

- Update `set_log.completed = 0` in database via `session_repository.saveSetLog`
