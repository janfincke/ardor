# Plan: Finish Confirmation for Unfinished Sets

## Context

Two "Finish" entry points exist:

1. `active_session_screen.dart` — `FilledButton` in bottom bar calls `FinishSession()` directly
2. `main.dart` — `onFinish` callback on `SessionStatusBar`, also calls `FinishSession()` directly

"Unfinished sets" = any `SetLog` where `completed == false` across all `ExerciseLog`s in `SessionActive.session.exerciseLogs`.

The abandon flow already uses a `showDialog<bool>` pattern — same pattern here.

No new model, bloc, or repository changes required.

---

## Task 1 — Extract unfinished-set count helper

**Context**  
Both touch points need to know whether there are unfinished sets. A shared helper avoids duplication and keeps the count logic in one place.

**Acceptance Criteria**

- A top-level function (or extension getter) `hasUnfinishedSets(SessionActive state) → bool` (or equivalent) is accessible from both `active_session_screen.dart` and `main.dart`.
- It returns `true` when at least one `SetLog` across all exercise logs has `completed == false`.
- It returns `false` when every set is completed or there are no sets at all.

**Location**  
Add to `lib/utils/session_utils.dart` (already imported in both files' context; `main.dart` imports it indirectly via the router setup — confirm import chain or add direct import).

**Verify**

```
# No automated test framework referenced in project — manual check:
# 1. Open a session with all sets completed → Finish should NOT show dialog
# 2. Open a session with ≥1 incomplete set → Finish should show dialog
```

---

## Task 2 — Add confirmation dialog in `active_session_screen.dart`

**Context**  
`_buildActiveSession` wires the `FilledButton` Finish directly to `FinishSession()`. Replace with a method that checks for unfinished sets first.

**Acceptance Criteria**

- A `_showFinishDialog(SessionActive state)` async method is added to `_ActiveSessionScreenState`.
- If `state` has no unfinished sets → dispatch `FinishSession()` immediately, no dialog.
- If `state` has unfinished sets → show `AlertDialog` with:
  - Title: `'Finish Workout?'`
  - Body: `'You have X unfinished set(s). Finish anyway?'` where X is the actual count.
  - Cancel button: dismisses dialog, does nothing.
  - Finish button: dispatches `FinishSession()`.
- `FilledButton` `onPressed` calls `() => _showFinishDialog(state)` instead of directly dispatching.
- Finish dialog button style matches the existing destructive-action pattern (no special color needed — finishing is the primary action, use default filled style or plain TextButton).

**Verify**

```
# In running app on active session screen:
# 1. All sets done   → tap Finish → no dialog, goes to summary
# 2. ≥1 set undone   → tap Finish → dialog appears with correct count
# 3. Tap Cancel      → dialog closes, session still active
# 4. Tap Finish (dialog) → session completes, navigates to summary
```

---

## Task 3 — Add confirmation dialog in `main.dart` status bar

**Context**  
`onFinish` callback on `SessionStatusBar` in `main.dart` fires `FinishSession()` + navigation immediately. Wrap with the same guard using `rootNavigatorKey.currentContext` (same pattern the abandon callback already uses).

**Acceptance Criteria**

- `onFinish` callback checks unfinished sets using the helper from Task 1.
- If no unfinished sets → dispatch `FinishSession()` + navigate to summary (existing behavior).
- If unfinished sets → show `AlertDialog` via `rootNavigatorKey.currentContext` with:
  - Title: `'Finish Workout?'`
  - Body: `'You have X unfinished set(s). Finish anyway?'` where X is the actual count.
  - Cancel button: dismisses, session remains active.
  - Finish button: dispatches `FinishSession()` + navigates to summary.
- `activeSession` is captured before `async` gap to avoid stale state in navigation URL.

**Verify**

```
# Navigate away from active session screen so status bar is visible:
# 1. All sets done   → tap status bar Finish → no dialog, goes to summary
# 2. ≥1 set undone   → tap status bar Finish → dialog appears with correct count
# 3. Tap Cancel      → dialog closes, status bar still visible, session active
# 4. Tap Finish (dialog) → session completes, navigates to summary
```

---

## Dependency Order

Task 1 → Task 2 → Task 3

Task 1 must land first (helper used by 2 and 3). Tasks 2 and 3 can be done in either order once Task 1 is done.

---

## Risk / Notes

- `main.dart` `onFinish` already navigates to summary by id (`/session/summary/${activeSession.session.id}`). Session id is stable — safe to capture before the `await showDialog` call.
- No BLoC changes. `FinishSession` event is already defined.
- No widget test scaffolding in project — verify steps are manual.
