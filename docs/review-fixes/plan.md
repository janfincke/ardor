# Review Fixes Plan

Synthesized from `review_bloc_state.md`, `review_persistence.md`, `review_ui_notifications.md`.
Ordered by data-integrity risk first, then races/crashes, then performance, then UX.

---

## Task 1 — Fix `saveSetLog` sessionId argument and `target_sets` persistence

**Context:** `_onUpdateSetLog`, `_onCompleteSet`, and `_onUndoCompleteSet` pass `event.exerciseLogId` as the first argument to `saveSetLog`, but the parameter is `sessionId`. When the `exercise_log` row doesn't exist, `_insertExerciseLog` writes a garbage `session_id`, breaking the FK and losing the set. Also, `saveSetLog` never updates `target_sets` on an existing `exercise_log` row, so history shows stale target counts after sets are added or removed.

**Files:** `lib/blocs/session/session_bloc.dart`, `lib/repositories/session_repository.dart`

**Acceptance Criteria:**

- All four `saveSetLog` call-sites in `SessionBloc` pass `currentState.session.id` as the first argument.
- `saveSetLog` updates `target_sets`, `target_reps`, and `target_weight` on the `exercise_logs` row when it already exists.
- No test regressions.

**Verify:**

```bash
flutter test test/blocs/session_bloc_test.dart
grep -n "saveSetLog(" lib/blocs/session/session_bloc.dart
```

Confirm all calls pass `currentState.session.id` except `_onAddSet` which already does.

---

## Task 2 — Fix stale-session cleanup and restore reliability

**Context:** `getInProgressSession` hard-deletes incomplete sessions older than 2 hours before applying the caller's `maxAge` filter. `main.dart` passes `maxAge: Duration(hours: 24)`, so any session between 2–24 hours old is silently destroyed. There is also no `ORDER BY`, making restore nondeterministic if multiple incomplete sessions exist, and an unsafe `as int` cast on `started_at` can crash on a corrupted row.

**File:** `lib/repositories/session_repository.dart`

**Acceptance Criteria:**

- Stale cleanup uses the `maxAge` parameter (or is removed entirely and the query filter handles it).
- `getInProgressSession` query includes `orderBy: 'started_at DESC'`.
- All `started_at` casts are null-safe (e.g., `(sessionMap['started_at'] as int?) ?? 0`).
- A session started 3 hours ago is restored when called with `maxAge: Duration(hours: 24)`.

**Verify:**

```bash
flutter test
```

Code review: confirm delete threshold, `orderBy`, and casts in `session_repository.dart`.

---

## Task 3 — Fix `RemoveSet` DB renumbering

**Context:** After `_onRemoveSet`, in-memory remaining sets are renumbered (`setNumber: i + 1`), but only the removed row is deleted from the DB. The surviving `set_logs` rows keep their old `set_number` values. On next restore, ordering diverges and subsequent operations targeting by `setNumber` hit the wrong record.

**Files:** `lib/blocs/session/session_bloc.dart`, `lib/repositories/session_repository.dart`

**Acceptance Criteria:**

- After removing a set, every surviving `set_log` row in the DB has a `set_number` matching its in-memory index + 1.
- Either a new repository method updates set numbers by `id`, or `_onRemoveSet` calls `update(session)` to persist the full corrected state.

**Verify:**

```bash
flutter test test/blocs/session_bloc_test.dart
```

---

## Task 4 — Fix notification spam and `NotificationService` fallback init

**Context:** `BlocListener<SessionBloc, SessionState>` calls `showSessionNotification` on every state change. Because `TickTimer` emits a new `SessionActive` every second, the notification plugin is hammered for the entire session lifetime. Additionally, `_GymTrackerAppState.initState` has a fallback `NotificationService()` that is never `init()`-ed, causing a silent platform failure on hot-restart or tests without injection.

**File:** `lib/main.dart`

**Acceptance Criteria:**

- Notification update only fires when the elapsed minute changes (or only on start/stop).
- Fallback `NotificationService()` is removed; `widget.notificationService` is treated as required (or the fallback explicitly calls `init()`).
- Notification listener tests still pass.

**Verify:**

```bash
flutter test test/services/notification_listener_test.dart
```

Code review: confirm `BlocListener` does not call `showSessionNotification` unconditionally inside `SessionActive`.

---

## Task 5 — Fix finish-session races and double-tap guard

**Context:** Three related race issues:

1. `handleStartSession` with `action == 'finish'` adds `FinishSession` then immediately pushes `/session?programId=...`, starting a new session before the old one is persisted as complete.
2. No reentrancy guard on `_showFinishDialog` or the overlay `onFinish` — rapid double-tap opens two dialogs and pushes the summary route twice.
3. When finish is triggered from the overlay, `main.dart` uses `_router.push('/session/summary/...')`; if `ActiveSessionScreen` is in the back-stack, its `BlocBuilder` catches `SessionCompleted` and calls `context.go(...)`, replacing the stack and racing the push.

**Files:** `lib/utils/session_utils.dart`, `lib/screens/active_session_screen.dart`, `lib/main.dart`

**Acceptance Criteria:**

- "Finish & Start New" awaits `SessionCompleted` state (or `completeSession` directly) before navigating to the new session route.
- `_showFinishDialog` and overlay `onFinish` both have a boolean guard preventing double-invocation.
- Only one code path handles `SessionCompleted` navigation. Either the overlay pushes and the screen ignores, or the screen handles and the overlay delegates.

**Verify:**

```bash
flutter test
```

Manual: rapid double-tap "Finish" produces exactly one summary screen.

---

## Task 6 — Fix `AbortSession` race and active session double-start

**Context:** `_onAbortSession` emits `SessionInitial` before `await _sessionRepository.delete(...)` completes, so a new `StartSession` can race the delete. `ActiveSessionScreen` schedules `_startSession()` 100ms after `initState` with only an instance-field guard; on hot-reload or widget rebuild, `_sessionStarted` resets and a second start event fires.

**Files:** `lib/blocs/session/session_bloc.dart`, `lib/screens/active_session_screen.dart`

**Acceptance Criteria:**

- `_onAbortSession` awaits the repository delete before emitting `SessionInitial`, or `handleStartSession` checks bloc state and defers while abort is in-flight.
- `_startSession` checks `if (bloc.state is SessionActive || bloc.state is SessionLoading) return;` before adding any event.
- `initState` 100ms delay may remain, but `_startSession` guard makes it safe.

**Verify:**

```bash
flutter test test/blocs/session_bloc_test.dart
```

---

## Task 7 — Fix `ExerciseCard` stale controllers and OS theme changes

**Context:** `_ExerciseCard.didUpdateWidget` only reinitialises controllers when `setLogs.length` changes. After `UndoCompleteSet`, `completed` flips but count stays the same, so controllers hold stale text. Also, `MaterialApp.router` has no `darkTheme` or `themeMode`; OS-level dark/light changes are ignored until the next `ThemeState` emission.

**Files:** `lib/screens/active_session_screen.dart`, `lib/main.dart`

**Acceptance Criteria:**

- Controllers re-sync (or fully reinitialise) when any set's `completed` flag changes, not just on count change.
- `MaterialApp.router` receives `theme`, `darkTheme`, and `themeMode: themeState.mode` so Flutter handles OS theme switches automatically.
- `ThemeBloc.getTheme` static method moved to `AppTheme` (or `main.dart` uses the bloc's mode directly).

**Verify:**

```bash
flutter test
flutter run
```

Toggle system dark mode while app runs; theme updates live.

---

## Task 8 — Add error logging and `UndoCompleteSet` tests

**Context:** Every persistence `catch` block in `SessionBloc` silently drops exceptions, making disk-full or schema errors invisible. There are zero bloc tests for `UndoCompleteSet`, which allowed the wrong `sessionId` bug to pass all 48 existing tests.

**Files:** `lib/blocs/session/session_bloc.dart`, `test/blocs/session_bloc_test.dart`

**Acceptance Criteria:**

- Every `catch` block in `SessionBloc` calls `debugPrint(e.toString())` (or `developer.log`).
- A `blocTest` for `UndoCompleteSet` exists, verifying state emission and that `saveSetLog` is called with the correct arguments.
- All tests pass.

**Verify:**

```bash
flutter test test/blocs/session_bloc_test.dart
flutter test
```
