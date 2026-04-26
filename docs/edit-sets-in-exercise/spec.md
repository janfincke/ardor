# Edit Sets in Exercise

## What

Allow users to edit, add, and remove sets within exercises already added to a program.

## Requirements

- Tap exercise in ProgramEditorScreen → open sheet to edit that exercise's sets
- Edit reps and weight for each set
- Add new sets (pre-filled with values from last set)
- Remove sets (minimum 1 set required)
- Changes persist when saving program

## Design

### UI Flow

1. In `_ExerciseEditorTile`, add "Edit" button next to set count
2. Tapping "Edit" opens `_EditExerciseSheet` (reuse structure from `_AddExerciseSheet`)
3. Sheet shows exercise name (read-only) and editable sets list
4. Same pattern as `_AddExerciseSheet`: add/remove sets, edit reps/weight per set

### Changes to `_ExerciseEditorTile`

```
trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    IconButton(
      icon: const Icon(Icons.edit),
      onPressed: () => _showEditExerciseSheet(exercise, index),
    ),
    IconButton(icon: const Icon(Icons.delete_outline), onPressed: onDelete),
    ReorderableDragStartListener(...),
  ],
)
```

### New Sheet: `_EditExerciseSheet`

- Reuses `_AddExerciseSheet` structure but accepts existing `Exercise`
- Renames "Add Exercise" to "Edit Exercise"
- "Save" button instead of "Add Exercise"
- Callback: `Function(Exercise) onSave`

### Validation

- At least 1 set required
- Reps must be positive integer
- Weight optional, must be valid number if provided

## Out of Scope

- Reordering sets within exercise (separate feature)
- Copying sets from one exercise to another
- Bulk editing across multiple exercises

## Testing

- Add exercise with 3 sets, edit middle set reps → verify save works
- Remove all but 1 set → verify blocked
- Edit weight to empty string → verify null stored
