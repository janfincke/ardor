# Gym Session Tracker

## What

Mobile app for tracking gym workouts. Users define exercise programs with target sets/reps, then log actual weight/reps during live sessions.

**Target Framework**: Flutter (Android/iOS)

## Requirements

### Program Management
- Create/edit/delete programs
- Each program has: name, list of exercises
- Each exercise has: name, target sets, target reps, target weight (optional)
- Exercise ordering matters (user defines sequence)
- Exercise name: free text, no predefined library

### Session Flow
1. **Select program** from home → tap to open detail → **Start Session**
2. Single scrollable view with all exercises
3. Each exercise collapsible, sets nested as rows
4. User types weight + reps, taps checkbox to complete set
5. Completed exercises auto-collapse
6. First exercise expanded by default, others collapsed
7. Editable until session ends
8. Session ends via "Finish Session" button
9. Summary shows stats + "Done" returns to home

### Data Persistence
- All data stored locally on device
- Programs persist indefinitely
- Sessions stored with timestamp, program reference, and all set logs
- Save after each set completion
- Partial sessions saved (user can abandon and progress persists)
- Sessions kept even if associated program deleted (display "[Deleted Program]")

## Architecture

### State Management
- **BLoC pattern** with flutter_bloc package
- Business logic separated from UI
- Events and states for each feature

### Data Layer
- **SQLite** via sqflite for local persistence
- Programs table, Sessions table, SetLogs table
- Repository pattern for data access

### Navigation
- **go_router** for declarative routing
- Named routes with path parameters

## Design

### Screens

1. **Home** (`/`)
   - Program list: name + exercise count + set count
   - "Create Program" button when empty
   - FAB for new program

2. **Program Detail** (`/program/:id`)
   - Program name
   - Exercise list
   - "Start Session" button
   - Edit button in app bar

3. **Program Editor** (`/program/edit/:id` or `/program/new`)
   - Program name input
   - Exercise list with ReorderableListView
   - "Add Exercise" via bottom sheet with fields: name, sets, reps, weight (optional)
   - Swipe to delete exercise (Dismissible)

4. **Active Session** (`/session/:programId`)
   - Elapsed time display ("32:15") via Timer
   - All exercises as collapsible ExpansionTile sections
   - Each set row: checkbox + "Set N: [__]kg x [__]reps"
   - Checkbox marks set complete
   - "Finish Session" button at bottom

5. **Session Summary** (`/session/summary`)
   - Exercises completed
   - Total sets logged
   - Total reps
   - Total volume (Σ weight × reps)
   - Duration (startedAt → completedAt)
   - "Done" button → return home

### Navigation Flow
```
Home → Program Detail → Active Session → Session Summary → Home
                      ↘ Program Editor (modal)
```

### Data Model

```dart
class Program {
  final String id;
  final String name;
  final List<Exercise> exercises;
  final DateTime createdAt;
}

class Exercise {
  final String id;
  final String name;
  final int targetSets;
  final int targetReps;
  final double? targetWeight; // kg, optional
}

class Session {
  final String id;
  final String programId;
  final String programName;
  final DateTime startedAt;
  final DateTime? completedAt;
  final List<ExerciseLog> exerciseLogs;
}

class ExerciseLog {
  final String exerciseId;
  final String exerciseName;
  final int targetSets;
  final int targetReps;
  final double targetWeight;
  final List<SetLog> setLogs;
}

class SetLog {
  final int setNumber;
  final int targetReps;
  final int actualReps;
  final double targetWeight;
  final double actualWeight;
  final bool completed;
}
```

### Database Schema

**programs**
| Column | Type |
|--------|------|
| id | TEXT PRIMARY KEY |
| name | TEXT NOT NULL |
| exercises_json | TEXT NOT NULL |
| created_at | INTEGER NOT NULL |

**sessions**
| Column | Type |
|--------|------|
| id | TEXT PRIMARY KEY |
| program_id | TEXT NOT NULL |
| program_name | TEXT NOT NULL |
| started_at | INTEGER NOT NULL |
| completed_at | INTEGER |

**exercise_logs**
| Column | Type |
|--------|------|
| id | TEXT PRIMARY KEY |
| session_id | TEXT NOT NULL |
| exercise_id | TEXT NOT NULL |
| exercise_name | TEXT NOT NULL |
| target_sets | INTEGER NOT NULL |
| target_reps | INTEGER NOT NULL |
| target_weight | REAL NOT NULL |

**set_logs**
| Column | Type |
|--------|------|
| id | TEXT PRIMARY KEY |
| exercise_log_id | TEXT NOT NULL |
| set_number | INTEGER NOT NULL |
| target_reps | INTEGER NOT NULL |
| actual_reps | INTEGER NOT NULL |
| target_weight | REAL NOT NULL |
| actual_weight | REAL NOT NULL |
| completed | INTEGER NOT NULL |

### Input Validation
- Exercise name: required, non-empty
- Target sets: required, integer 1-99
- Target reps: required, integer 1-999
- Target weight: optional, positive decimal
- Actual weight: required, positive decimal
- Actual reps: required, positive integer

### UI Components
- Card-based list items
- TextFormField with OutlineInputBorder
- CheckboxListTile for sets
- ExpansionTile for collapsible exercises
- BottomSheet for exercise editor
- SnackBar for confirmations

## Project Structure

```
lib/
├── main.dart
├── app.dart
├── router.dart
├── models/
│   ├── program.dart
│   ├── session.dart
│   └── ...
├── repositories/
│   ├── program_repository.dart
│   └── session_repository.dart
├── blocs/
│   ├── program/
│   │   ├── program_bloc.dart
│   │   ├── program_event.dart
│   │   └── program_state.dart
│   └── session/
│       ├── session_bloc.dart
│       ├── session_event.dart
│       └── session_state.dart
├── screens/
│   ├── home_screen.dart
│   ├── program_detail_screen.dart
│   ├── program_editor_screen.dart
│   ├── active_session_screen.dart
│   └── session_summary_screen.dart
├── widgets/
│   ├── program_list_tile.dart
│   ├── exercise_list_tile.dart
│   ├── set_row.dart
│   └── add_exercise_sheet.dart
└── theme.dart
```

## Testing Strategy

- Unit tests for repositories (CRUD operations)
- BLoC tests for state transitions
- Widget tests for key UI components

## Out of Scope

- Cloud sync / multi-device
- Rest timers
- Progressive overload suggestions
- Workout history/stats dashboard
- Session resume after app kill
- Social features
- Export/import data
- Exercise library/presets
- iOS build (future consideration)