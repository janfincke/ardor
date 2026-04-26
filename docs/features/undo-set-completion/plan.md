# Undo Set Completion - Implementation Plan

## Tasks

### Task 1: Add UndoCompleteSet Event

**File**: `lib/blocs/session/session_event.dart`

Add new event class:

```dart
class UndoCompleteSet extends SessionEvent {
  final String exerciseLogId;
  final int setNumber;

  const UndoCompleteSet({required this.exerciseLogId, required this.setNumber});

  @override
  List<Object?> get props => [exerciseLogId, setNumber];
}
```

**Verify**: `flutter analyze lib/blocs/session/session_event.dart` passes

---

### Task 2: Add UndoCompleteSet Handler to SessionBloc

**File**: `lib/blocs/session/session_bloc.dart`

1. Register event in constructor:

   ```dart
   on<UndoCompleteSet>(_onUndoCompleteSet);
   ```

2. Add handler `_onUndoCompleteSet`:
   - Find target exerciseLog and setLog
   - Set `completed: false` on setLog
   - Re-expand exercise if it was auto-collapsed after completion
   - Call `_sessionRepository.saveSetLog()` to persist

**Verify**: `flutter analyze lib/blocs/session/session_bloc.dart` passes

---

### Task 3: Wire Up Undo Button in UI

**File**: `lib/screens/active_session_screen.dart`

In `_SetRow` widget, replace:

```dart
if (setLog.completed)
  const Icon(Icons.check_circle, color: Colors.green)
else
  IconButton(icon: const Icon(Icons.check), onPressed: onComplete),
```

With undo-enabled button (add `onUndo` callback to `_SetRow`):

```dart
if (setLog.completed)
  IconButton(
    icon: const Icon(Icons.check_circle, color: Colors.green),
    onPressed: onUndo,  // triggers undo
    tooltip: 'Undo completion',
  )
else
  IconButton(icon: const Icon(Icons.check), onPressed: onComplete),
```

1. Add `required this.onUndo` parameter to `_SetRow`
2. Pass `onUndo: () => widget.onUndo(setLog.setNumber)` in `_ExerciseExpansionTile`
3. Add `final Function(int setNumber) onUndo` to `_ExerciseExpansionTile`
4. Wire `onUndo` through `_buildActiveSession` to dispatch `UndoCompleteSet`

**Verify**: `flutter analyze lib/screens/active_session_screen.dart` passes

---

## Dependency Order

1. Event → 2. Handler → 3. UI

## Test Plan

Manual test:

1. Start session
2. Complete a set (tap checkmark)
3. Verify checkmark appears
4. Tap checkmark again
5. Verify set reverts to incomplete state
6. Verify text fields re-enabled
7. Verify progress counter updated
8. Restart app, verify undo persisted
