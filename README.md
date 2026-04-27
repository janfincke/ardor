# Ardor

A no-nonsense gym workout tracker built with Flutter. Create programs, log live sessions, and review your training history — all stored locally on your device.

## Features

- **Program Management** — Build workout programs with custom exercises, target sets/reps/weight, and drag-to-reorder.
- **Live Session Tracking** — Run through your workout with collapsible exercise cards, checkbox-per-set completion, and an elapsed timer.
- **Persistent Sessions** — Sessions auto-save after every set. Abandon and resume later within 24 hours.
- **Session Summary** — See total sets, reps, volume, and duration when you finish.
- **Workout History** — Browse past sessions. Records survive even if the original program is deleted.
- **Dark Mode** — Toggle between light and dark themes.
- **Session Notification** — Ongoing notification while a session is active.
- **Session Status Bar** — Global overlay to jump back into or finish an active session from any screen.

## Tech Stack

| Layer            | Package / Tech                                            |
| ---------------- | --------------------------------------------------------- |
| Framework        | Flutter                                                   |
| State Management | `flutter_bloc` (BLoC pattern)                             |
| Navigation       | `go_router`                                               |
| Local Database   | `sqflite` (SQLite)                                        |
| DI / Testing     | `mocktail`, `bloc_test`                                   |
| UI               | Material 3, `google_fonts`, `flutter_local_notifications` |

## Getting Started

### Prerequisites

- Flutter SDK ^3.11.5
- Android SDK (or Xcode for iOS)

### Build

Generate build-time constants (commit hash, etc.) before building:

```bash
dart tool/generate_build_info.dart
flutter build apk
```

Or use the convenience script:

```bash
bash tool/build.sh apk
```

### Run

```bash
flutter pub get
dart tool/generate_build_info.dart
flutter run
```

## Architecture

```
lib/
├── blocs/               # BLoCs: program, session, history, theme
├── models/              # Data models: Program, Exercise, Session, SetLog, ...
├── repositories/        # Data access layer (SQLite)
├── screens/             # UI screens (go_router pages)
├── widgets/             # Shared widgets (set rows, status bar, etc.)
├── database/            # Database helper & migrations
├── router.dart          # go_router configuration
└── theme.dart           # Light / dark theme definitions
```

- **BLoC** handles all business logic; UI only renders and dispatches events.
- **Repository** pattern abstracts SQLite CRUD.
- **go_router** manages deep-linkable routes.

## Testing

```bash
flutter test
```

Tests cover:

- Repository CRUD operations
- BLoC state transitions
- Key widget interactions

## Future Ideas

- Cloud sync / multi-device (probably not)
- Rest timers between sets
- Progressive overload suggestions
- Social features
- Exercise library / presets
- Data export / import
