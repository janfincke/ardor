# Persistent Storage — Spec

## What

Fix and complete the persistence layer so all user data (programs and workout history) is reliably saved to SQLite and survives app restarts, including mid-session interruptions.

The storage infrastructure (SQLite schema, `DatabaseHelper`, `ProgramRepository`, `SessionRepository`) already exists. The gaps are:

1. `ProgramBloc` mutates in-memory state without calling the repository for `AddProgram` / `UpdateProgram`.
2. `AddSet` / `RemoveSet` in `SessionBloc` update in-memory state only — new/removed sets are lost on app kill.
3. Abandoned sessions (via `AbortSession`) are never deleted from the DB, silently accumulating.
4. In-progress sessions are never restored on cold start — the `getInProgressSession` query exists but is never called.

---

## Requirements

### R1 — Program write-through in `ProgramBloc`

- `_onAddProgram` must call `_programRepository.create(event.program)` before emitting the new state.
- `_onUpdateProgram` must call `_programRepository.update(event.program)` before emitting updated state.
- Both handlers become `async`. Errors emit `ProgramError`.
- `ProgramEditorScreen` keeps its direct repository calls **removed** — persistence goes through the bloc exclusively. The screen dispatches events and awaits the resulting state (or listens via `BlocListener`).

> **Assumption**: `ProgramEditorScreen` currently calls `_programRepository.create/update` directly _and_ dispatches the bloc event — a dual-write. Consolidating into the bloc is the safe single-write path.

### R2 — Persist `AddSet` / `RemoveSet` in `SessionBloc`

- `_onAddSet` persists the new `SetLog` to the DB via `_sessionRepository.saveSetLog(...)` after emitting the state update.
- `_onRemoveSet` deletes the removed `SetLog` from the DB. `SessionRepository` needs a new `deleteSetLog(String setLogId)` method.
- Both handlers become `async`.

### R3 — Delete abandoned session on `AbortSession`

- `_onAbortSession` calls `_sessionRepository.delete(session.id)` before resetting state.
- If delete fails, state still resets (best-effort cleanup; error is logged, not surfaced to user).

### R4 — Restore in-progress session on cold start

- `main()` calls `SessionRepository().getInProgressSession(maxAge: Duration(hours: 24))` after `WidgetsFlutterBinding.ensureInitialized()`.
- If a session is found, `SessionBloc` is initialised with `LoadSession` event (the `LoadSession` handler already handles this correctly).
- If no session found, app starts normally with `SessionInitial`.
- `maxAge: 24h` — sessions older than 24 hours are treated as stale and ignored (not deleted).

> **Assumption**: The existing `getInProgressSession` with `maxAge` covers the staleness requirement. Stale sessions remain in DB (as partial history) but are not auto-resumed.

---

## Design

### `ProgramBloc` changes

```dart
Future<void> _onAddProgram(AddProgram event, Emitter<ProgramState> emit) async {
  final currentState = state;
  try {
    await _programRepository.create(event.program);
    // update in-memory list
  } catch (e) {
    emit(ProgramError('Failed to save program: $e'));
  }
}

Future<void> _onUpdateProgram(UpdateProgram event, Emitter<ProgramState> emit) async {
  final currentState = state;
  try {
    await _programRepository.update(event.program);
    // update in-memory list
  } catch (e) {
    emit(ProgramError('Failed to update program: $e'));
  }
}
```

`ProgramEditorScreen._saveProgram()` removes the direct `_programRepository` calls; it dispatches `AddProgram`/`UpdateProgram` and waits for bloc state via `BlocListener` before navigating.

### `SessionRepository` — new method

```dart
Future<void> deleteSetLog(String setLogId) async {
  final db = await _dbHelper.database;
  await db.delete('set_logs', where: 'id = ?', whereArgs: [setLogId]);
}
```

### `SessionBloc` changes

`_onAddSet` — make async, call `saveSetLog` after emit.  
`_onRemoveSet` — make async, call `deleteSetLog` after emit. Uses the set log's `id` from the updated list before removal.  
`_onAbortSession` — make async, call `_sessionRepository.delete(session.id)` if state is `SessionActive`.

### `main.dart` changes

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final inProgressSession = await SessionRepository()
      .getInProgressSession(maxAge: const Duration(hours: 24));
  runApp(GymTrackerApp(inProgressSessionId: inProgressSession?.id));
}
```

`GymTrackerApp` accepts `inProgressSessionId` and dispatches `LoadSession` on `SessionBloc` init if non-null.

---

## Schema changes

None. All four changes use the existing schema.

---

## Testing Strategy

### Unit — `ProgramBloc`

- `AddProgram` calls `repository.create` and emits `ProgramLoaded`.
- `AddProgram` emits `ProgramError` when `repository.create` throws.
- `UpdateProgram` calls `repository.update` and emits `ProgramLoaded`.
- `UpdateProgram` emits `ProgramError` when `repository.update` throws.
- Existing tests that mock `repository.create` but didn't verify the call — verify the call now.

### Unit — `SessionBloc`

- `AddSet` calls `repository.saveSetLog` with the new set.
- `RemoveSet` calls `repository.deleteSetLog` with the removed set's id.
- `AbortSession` calls `repository.delete(sessionId)` when state is `SessionActive`.
- `AbortSession` still emits `SessionInitial` even if `repository.delete` throws.

### Unit — `SessionRepository`

- `deleteSetLog` executes `DELETE FROM set_logs WHERE id = ?`.

### Integration — cold-start restore

- Can be verified manually: start session, kill app, relaunch → active session screen resumes.
- Optional: write a repository-level test that creates an in-progress session and `getInProgressSession` returns it.

---

## Out of Scope

- Cloud sync or export/import.
- Auto-cleanup of old abandoned sessions (manual delete via history screen is sufficient).
- Unit weight (kg/lb) toggle — separate feature.
- Restoring sessions older than 24 hours.
- Migration of existing partial sessions already in DB.
