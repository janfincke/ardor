# Undo Set Completion - Implementation Plan

## Context

Active session shows checkmark icon for completed sets. User cannot undo accidentally checked sets. Need undo button to revert set to incomplete state.

## Tasks

### 1. Add UndoCompleteSet Event

- **Context**: New event to toggle set completion
- **Acceptance Criteria**:
  - `UndoCompleteSet` class in session_event.dart
  - Fields: exerciseLogId, setNumber
  - Extends SessionEvent, implements Equatable
- **Verify**: `flutter analyze` passes

### 2. Add Undo Handler in SessionBloc

- **Context**: Handle undo event to toggle completed flag
- **Acceptance Criteria**:
  - `_onUndoCompleteSet` method finds set by exerciseLogId + setNumber
  - Sets completed = false
  - Persists to database via saveSetLog
  - Similar structure to `_onCompleteSet`
- **Verify**: Completing then undoing shows reverts UI to editable state

### 3. Update \_SetRow UI

- **Context**: Replace static check icon with undo button
- **Acceptance Criteria**:
  - When completed: show undo IconButton with tooltip "Undo"
  - Tapping fires `UndoCompleteSet` event
  - Button uses Icons.undo or Icons.check_circle_outline
- **Verify**: Tap undo → inputs re-enable, reps/weight editable

## Dependency Order

```
Event → Bloc Handler → UI Update
```

## Notes

- Undo only available for completed sets
- Re-enables weight/reps text fields after undo
- No confirmation dialog needed (undo is reversible)
