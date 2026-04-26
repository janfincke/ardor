# Persistent Storage — Plan

## Task order

```
T1 → T2 → T3 → T4
```

All four tasks are independent at the code level but ordered by risk/blast radius: repository first, then bloc fixes, then screen cleanup, then cold-start wiring.

---

## T1 — Add `deleteSetLog` to `SessionRepository`

**Context**  
`SessionRepository` can save and delete whole sessions but has no way to delete a single `set_log` row. `RemoveSet` in `SessionBloc` needs this.

**Files**  
`lib/repositories/session_repository.dart`  
`test/repositories/repositories_test.dart`

**Acceptance Criteria**

- `SessionRepository` has a new public method `Future<void> deleteSetLog(String setLogId)`.
- The method executes `DELETE FROM set_logs WHERE id = ?` with the given id.
- A unit test verifies the correct SQL call is made via `MockDatabase`.

**Verify**

```bash
cd G:/dev/gym_app/gym-session-tracker
flutter test test/repositories/repositories_test.dart
```

All repository tests pass with no new failures.

---

## T2 — Fix `ProgramBloc`: persist `AddProgram` and `UpdateProgram`

**Context**  
`_onAddProgram` and `_onUpdateProgram` currently update in-memory state only — no DB write. The `ProgramEditorScreen` compensates by calling `_programRepository.create/update` directly before dispatching the event, creating a dual-write. This task fixes the bloc; T3 removes the screen's redundant calls.

**Files**  
`lib/blocs/program/program_bloc.dart`  
`test/blocs/program_bloc_test.dart`

**Acceptance Criteria**

- `_onAddProgram` is `async` and calls `_programRepository.create(event.program)` before emitting `ProgramLoaded`.
- On `create` failure, emits `ProgramError('Failed to save program: ...')` and does **not** update the list.
- `_onUpdateProgram` is `async` and calls `_programRepository.update(event.program)` before emitting `ProgramLoaded`.
- On `update` failure, emits `ProgramError('Failed to update program: ...')` and does **not** update the list.
- Existing test `'emits [ProgramLoaded] with new program when AddProgram succeeds'` is updated to `verify(() => mockRepository.create(any())).called(1)`.
- Two new tests cover the error paths for `AddProgram` and `UpdateProgram`.
- A new test covers the success path for `UpdateProgram` (none currently exists).

**Verify**

```bash
flutter test test/blocs/program_bloc_test.dart
```

All program bloc tests pass.

---

## T3 — Fix `SessionBloc`: persist `AddSet`, `RemoveSet`, and `AbortSession`

**Context**  
Three handlers are missing DB writes:

- `_onAddSet` (sync, no persist) — new set lost on app kill.
- `_onRemoveSet` (sync, no persist) — removed set reappears on resume.
- `_onAbortSession` (sync) — partial session rows accumulate in DB forever.

`_onRemoveSet` must capture the set log's `id` **before** modifying the list, then call the new `deleteSetLog` from T1.

**Files**  
`lib/blocs/session/session_bloc.dart`  
`test/blocs/session_bloc_test.dart`

**Acceptance Criteria**

- `_onAddSet` is `async`; after emitting updated state it calls `_sessionRepository.saveSetLog(sessionId, exerciseLog, newSetLog)`. Failures are silent (matching existing pattern for set operations).
- `_onRemoveSet` is `async`; it captures the `SetLog.id` of the set being removed from `currentState` **before** emitting, then calls `_sessionRepository.deleteSetLog(removedSetLogId)`. Failures are silent.
- `_onAbortSession` is `async`; when state is `SessionActive` it calls `_sessionRepository.delete(session.id)`. If delete throws, the error is ignored and state still resets to `SessionInitial`.
- `_onAbortSession` is a no-op (still resets to `SessionInitial`) when state is not `SessionActive`.
- Four new bloc tests:
  1. `AddSet` calls `repository.saveSetLog` with the correct `exerciseLogId` and a set log whose `setNumber` equals the new count.
  2. `RemoveSet` calls `repository.deleteSetLog` with the id of the removed set.
  3. `AbortSession` calls `repository.delete(sessionId)` when `SessionActive`.
  4. `AbortSession` emits `SessionInitial` even when `repository.delete` throws.

**Verify**

```bash
flutter test test/blocs/session_bloc_test.dart
```

All session bloc tests pass including new ones.

---

## T4 — Clean up `ProgramEditorScreen` + wire cold-start session restore

**Context**  
Two unrelated loose ends consolidated here because both touch initialisation:

**4a — Remove dual-write from `ProgramEditorScreen`**  
After T2, the bloc owns persistence. The screen's direct `_programRepository.create/update` calls in `_saveProgram` are now redundant and must be removed. The `_programRepository` field and its import can also be removed if `_loadProgram` is the only remaining use — keep `_loadProgram` as-is (read-only, fine to stay in the screen).

**4b — Restore in-progress session on cold start**  
`main()` queries for an in-progress session and passes its id to `GymTrackerApp`, which dispatches `LoadSession` on `SessionBloc` init.

**Files**  
`lib/screens/program_editor_screen.dart`  
`lib/main.dart`

**Acceptance Criteria**

_4a_

- `_saveProgram` no longer calls `_programRepository.update(program)` or `_programRepository.create(program)`.
- `_saveProgram` dispatches `UpdateProgram(program)` or `AddProgram(program)` (unchanged).
- `_programRepository` field is retained only if still used by `_loadProgram`; no unused imports remain.
- `context.pop(true)` still executes after dispatching — navigation behaviour is unchanged.

_4b_

- `main()` is `async` and calls `WidgetsFlutterBinding.ensureInitialized()` (already present).
- After binding init, calls `SessionRepository().getInProgressSession(maxAge: const Duration(hours: 24))`.
- `GymTrackerApp` gains an optional `String? inProgressSessionId` constructor parameter.
- In `_GymTrackerAppState.initState`, if `inProgressSessionId != null`, the `SessionBloc` is created with `..add(LoadSession(inProgressSessionId!))` instead of the default no-op init.
- If `getInProgressSession` returns null or throws, app starts normally with `SessionInitial`.

**Verify**

_4a — static check (no runtime needed)_

```bash
flutter analyze lib/screens/program_editor_screen.dart
```

No warnings, no unused imports.

_4b — manual_

1. Run app, start a session (tap Start on any program).
2. Hot-restart or kill + relaunch the app.
3. App opens with the active session screen showing the in-progress session (elapsed time restarts from actual difference).

_Full suite_

```bash
flutter test
```

All tests pass.
