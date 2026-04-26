# Always Show Exercises on Active Session Screen

## What

Remove collapse/expand behavior for exercises. All exercises and their sets always visible on active session screen.

## Requirements

- Exercises render fully expanded by default
- No toggle/dropdown to collapse
- Sets always visible under each exercise
- No visual expand indicator (chevron)

## Changes

### SessionBloc (lib/blocs/session/session_bloc.dart)

- Remove `expandedExerciseIds` field from `SessionActive`
- Remove `ExpandExercise` event and `_onExpandExercise` handler
- Remove `CollapseExercise` event and `_onCollapseExercise` handler
- Remove auto-expand logic in `_onCompleteSet` and `_onUndoCompleteSet`

### SessionState (lib/blocs/session/session_state.dart)

- Remove `expandedExerciseIds` field and `copyWith` param
- Update `props` to exclude `expandedExerciseIds`

### SessionEvent (lib/blocs/session/session_event.dart)

- Remove `ExpandExercise` class
- Remove `CollapseExercise` class

### ActiveSessionScreen (lib/screens/active_session_screen.dart)

- Replace `ExpansionTile` with `Card` containing `Column`
- Remove `isExpanded` and `onToggle` from `_ExerciseExpansionTile`
- Simplify `_ExerciseExpansionTile` to always render sets
- Remove expand state passing from `ListView.builder`

## Out of Scope

- Changes to other screens or blocs
- Database schema changes (exercise log structure unchanged)
