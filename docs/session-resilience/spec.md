# Session Resilience

## What

Users can use their device (switch apps, lock screen, receive calls) during a workout without losing session progress. Session continues seamlessly when they return.

## Requirements

### Timer Accuracy

- Elapsed time calculated from `Session.startedAt` timestamp in DB
- Timer display updates every second while app is in foreground
- Timer shows correct cumulative duration regardless of background time
- **Current**: Uses in-memory `_elapsedSeconds` counter that resets on background

### Session Restoration

- On app launch, check for any incomplete session in DB
- If incomplete session exists, navigate directly to `ActiveSessionScreen` with that session
- Restore session with correct elapsed time from `startedAt`
- **Current**: No restoration logic; user would lose session on app kill

### Resume Behavior

- Resume session at same state as when user left
- Expanded/collapsed exercises restored
- All set logs (completed/incomplete) preserved
- No data loss from app termination

## Design

### Timer Calculation

Replace in-memory counter with time-based calculation:

```dart
// Instead of:
int elapsedSeconds = 0; // incremented by timer
timer.periodic(1s, (_) => elapsedSeconds++);

// Use:
final elapsedSeconds = DateTime.now().difference(session.startedAt).inSeconds;
```

Timer still runs for display refresh, but value comes from `startedAt`.

### Session Repository Changes

Add method to find incomplete session:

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

### Router Update

Support both `programId` (new session) and `sessionId` (restore):

```dart
GoRoute(
  path: '/session',
  builder: (context, state) {
    final programId = state.pathParameters['programId'];
    final sessionId = state.uri.queryParameters['sessionId'];
    return ActiveSessionScreen(
      programId: programId,
      sessionId: sessionId,
    );
  },
)
```

### SessionBloc Changes

1. Accept optional `sessionId` parameter
2. If `sessionId` provided, load existing session from DB
3. If only `programId`, create new session (current behavior)
4. Calculate `elapsedSeconds` from `session.startedAt`

### App Initialization

On app start, check for in-progress session and redirect:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sessionRepo = SessionRepository();
  final inProgressSession = await sessionRepo.getInProgressSession();

  runApp(GymTrackerApp(
    initialSessionId: inProgressSession?.id,
  ));
}
```

### Navigation Logic

- HomeScreen checks `initialSessionId` in constructor
- If set, push to ActiveSessionScreen on mount
- Option A: Auto-navigate (seamless resume)
- Option B: Show banner "Resume workout?" with button

**Decision**: Option A (auto-navigate) is simpler and matches user expectation of "continue where I left off".

## Out of Scope

- Background execution / foreground service (not needed with timestamp approach)
- Push notifications for session reminders
- Session pause/resume controls
- Cross-device session sync

## Testing Strategy

1. **Timer accuracy**: Start session, background app for 30s, return — timer shows ~30s extra
2. **Session restore**: Start session, kill app, reopen — session restored with correct state
3. **Set completion**: Complete sets, background, return — completed sets still marked
4. **Route params**: Navigate with `sessionId` query param — existing session loaded
