# Gym Session Tracker - Implementation Plan

## Context

Flutter app for gym workout tracking. Spec defines: program management, live session logging, local persistence with SQLite, BLoC state management, go_router navigation.

## Tasks

### 1. Project Setup
- **Context**: Scaffold Flutter project with dependencies
- **Acceptance Criteria**:
  - `flutter create gym_session_tracker` completes without error
  - `pubspec.yaml` includes: flutter_bloc, sqflite, go_router, uuid, equatable
  - `flutter run` launches blank app on simulator
- **Verify**: `flutter run` in project directory

### 2. Data Models
- **Context**: Define core domain models matching spec data model
- **Acceptance Criteria**:
  - Program, Exercise, Session, ExerciseLog, SetLog classes created
  - All fields match spec types (String ids, DateTime timestamps, etc.)
  - Exercise.targetWeight is nullable double
  - SetLog.completed is bool
- **Verify**: `flutter test` passes model unit tests

### 3. Database Layer
- **Context**: SQLite tables and repository pattern
- **Acceptance Criteria**:
  - Database helper creates programs, sessions, exercise_logs, set_logs tables
  - ProgramRepository: create, read, update, delete, list all
  - SessionRepository: create, addSet, complete, getById, listByProgram
  - JSON serialization for nested lists (exercises, logs)
- **Verify**: `flutter test` passes repository integration tests

### 4. BLoC Structure
- **Context**: State management with events/states
- **Acceptance Criteria**:
  - ProgramBloc: loadPrograms, addProgram, updateProgram, deleteProgram
  - SessionBloc: startSession, logSet, completeSession
  - Events extend Equatable, States extend Equatable
  - BLoC emits Loading, Loaded, Error states appropriately
- **Verify**: `flutter test` passes bloc unit tests

### 5. Navigation Setup
- **Context**: go_router declarative routing
- **Acceptance Criteria**:
  - Routes: `/` (Home), `/program/:id` (Detail), `/program/edit/:id` (Editor), `/program/new` (New), `/session/:programId` (Active), `/session/summary` (Summary)
  - Deep linking config ready
  - Navigator with MaterialPageRoute fallback
- **Verify**: Navigate between all screens without crash

### 6. Home Screen
- **Context**: Program list with FAB
- **Acceptance Criteria**:
  - ListView of programs showing name, exercise count, set count
  - Empty state with "Create Program" message
  - Tap program → navigate to detail
  - FAB tap → navigate to new program editor
- **Verify**: Create first program via UI, appears in list

### 7. Program Detail Screen
- **Context**: View program with exercises, start session
- **Acceptance Criteria**:
  - Display program name
  - List exercises with sets/reps/weight
  - "Start Session" button → active session
  - AppBar edit button → program editor
  - AppBar delete button with confirmation
- **Verify**: Start session opens active session view

### 8. Program Editor Screen
- **Context**: Create/edit programs with exercise management
- **Acceptance Criteria**:
  - TextFormField for program name
  - ReorderableListView of exercises with drag handles
  - Swipe to delete exercise (Dismissible)
  - "Add Exercise" opens bottom sheet with: name, sets, reps, weight (optional)
  - Save validates: name required, sets 1-99, reps 1-999
  - Save button creates/updates program and pops
- **Verify**: Create program with 3 exercises, reorder, delete one, save

### 9. Active Session Screen
- **Context**: Live session with timer and set logging
- **Acceptance Criteria**:
  - AppBar shows elapsed time (updates every second)
  - All exercises as ExpansionTile sections
  - First exercise expanded by default
  - Each set row: Checkbox + "Set N: [weight input]kg x [reps input]reps"
  - Completing all sets in exercise auto-collapses it
  - Input fields auto-filled with target values
  - "Finish Session" button at bottom
  - Session auto-saved after each set completion
- **Verify**: Log 3 sets for one exercise, timer increments, session saved

### 10. Session Summary Screen
- **Context**: Post-session statistics
- **Acceptance Criteria**:
  - Display: exercises completed, total sets, total reps, total volume
  - Duration shown as "HH:MM:SS"
  - "Done" button → navigate to home (pop multiple)
  - Back button disabled (user must tap Done)
- **Verify**: Complete session → summary shows correct stats

### 11. Theme & Polish
- **Context**: Consistent styling
- **Acceptance Criteria**:
  - AppTheme with primary color (blue), Scaffold background
  - Card-based list items
  - Consistent text styles (titleMedium for list items)
  - Form field styling (OutlineInputBorder)
  - Loading indicators during async operations
- **Verify**: All screens visually consistent

### 12. Final Verification
- **Context**: Full flow test
- **Acceptance Criteria**:
  - Create program with 3 exercises
  - Start session, log sets for all exercises
  - Finish session, view summary
  - Summary stats correct
  - Session persists after app restart
- **Verify**: Manual test or integration test passes

## Dependency Order

```
Setup → Models → Database → BLoC → Navigation → Screens (Home → Detail → Editor)
                                                              ↓
                                                    Active Session → Summary
                                                              ↓
                                                    Theme → Final Verification
```

## Notes

- Each task leaves app in working state
- Partial sessions persist (can abandon and resume)
- Deleted programs keep session history
- All validation errors shown via SnackBar