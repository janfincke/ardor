# Session Resilience Implementation Plan

## Task 1: Repository method to find in-progress session

**File**: `lib/repositories/session_repository.dart`

Add method after `getCompleted()`:

```dart
Future<Session?> getInProgressSession() async {
  final db = await _dbHelper.database;
  final maps = await db.query(
    'sessions',
    where: 'completed_at IS NULL',
    limit: 1,
  );
  if (maps.isEmpty) return null;
  return getById(maps.first['id'] as String);
}
```

**Acceptance**: `await SessionRepository().getInProgressSession()` returns `null` when no active session, or the session when one exists.

**Verify**: `dart test test/repositories/session_repository_test.dart` (create test if needed)

---

## Task 2: Fix timer to use timestamp

**File**: `lib/blocs/session/session_bloc.dart`

Change `_onTickTimer` and state initialization:

```dart
void _onTickTimer(TickTimer event, Emitter<SessionState> emit) {
  final currentState = state;
  if (currentState is SessionActive) {
    final elapsed = DateTime.now().difference(currentState.session.startedAt).inSeconds;
    emit(currentState.copyWith(elapsedSeconds: elapsed));
  }
}
```

Update `_onStartSession` to pass 0 initially (timer recalculates on first tick).

**Acceptance**: Timer shows correct time even after 30+ seconds in background (recalculate from `startedAt`, not increment).

**Verify**: Manual test - start session, background 30s, return, timer shows ~30s.

---

## Task 3: Router supports sessionId query param

**File**: `lib/router.dart`

Change session route to accept optional query param:

```dart
GoRoute(
  path: '/session',
  builder: (context, state) {
    final programId = state.uri.queryParameters['programId'];
    final sessionId = state.uri.queryParameters['sessionId'];
    return ActiveSessionScreen(
      programId: programId,
      sessionId: sessionId,
    );
  },
)
```

Update navigation from `ProgramDetailScreen`:

```dart
context.push('/session?programId=$programId');
```

**Acceptance**: `/session?programId=xyz` and `/session?sessionId=xyz` both route correctly.

**Verify**: `flutter run` - navigate to program, start session, URL shows query param.

---

## Task 4: ActiveSessionScreen accepts sessionId

**File**: `lib/screens/active_session_screen.dart`

Add `sessionId` parameter:

```dart
class ActiveSessionScreen extends StatefulWidget {
  final String? programId;
  final String? sessionId; // NEW

  const ActiveSessionScreen({
    super.key,
    this.programId,
    this.sessionId,
  });
```

Update `_startSession()`:

```dart
Future<void> _startSession() async {
  final bloc = context.read<SessionBloc>();
  if (widget.sessionId != null) {
    bloc.add(LoadSession(widget.sessionId!));
  } else if (widget.programId != null) {
    final program = await _programRepository.getById(widget.programId!);
    if (program != null && mounted) {
      bloc.add(StartSession(program));
    }
  }
}
```

**Acceptance**: Screen loads existing session when `sessionId` provided, creates new when `programId` provided.

**Verify**: Test both paths manually.

---

## Task 5: App checks for in-progress session on startup

**File**: `lib/main.dart`

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sessionRepo = SessionRepository();
  final inProgress = await sessionRepo.getInProgressSession();

  runApp(GymTrackerApp(initialSessionId: inProgress?.id));
}

class GymTrackerApp extends StatelessWidget {
  final String? initialSessionId;

  const GymTrackerApp({super.key, this.initialSessionId});
```

**Acceptance**: App launches, finds in-progress session, navigates to it automatically.

**Verify**: Start session, kill app, reopen - lands directly in active session.

---

## Task 6: Export new repository method

**File**: `lib/repositories/repositories.dart`

```dart
export 'session_repository.dart';
```

Already exports everything via `show` or `export *`. Verify no changes needed.

---

## Dependency Order

1. Task 1 (repository) - foundation
2. Task 2 (timer) - independent, testable alone
3. Task 3 (router) - enables routing
4. Task 4 (screen) - uses repo and bloc
5. Task 5 (app init) - wires everything

## Risk Notes

- `Session.startedAt` is already persisted in DB - no schema change needed
- Timer recalculation may cause brief flash of old value on resume (acceptable)
- If multiple in-progress sessions exist, `getInProgressSession()` returns first (edge case; no multi-session support in app)
