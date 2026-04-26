# Plan: Active Session Button Layout

## Context

`lib/screens/active_session_screen.dart` — `_buildActiveSession` method.

Current state:

- `AppBar.actions` has an `Abandon` `TextButton`
- Bottom bar (`SafeArea > Container > Row`) has two children:
  1. `IconButton` (back arrow, `context.pop()`)
  2. `FilledButton` (Finish)

Target state:

- No `Abandon` in `AppBar`
- Bottom bar has two children:
  1. `OutlinedButton` or `TextButton` — Abandon (calls `_showAbandonDialog`)
  2. `FilledButton` — Finish
- Back arrow `IconButton` removed

---

## Task 1 — Reorganize buttons in `_buildActiveSession`

**File:** `lib/screens/active_session_screen.dart`

**Changes:**

1. Delete `actions` from `AppBar` (removes Abandon from top).
2. In bottom `Row`, replace `IconButton(arrow_back)` with an `OutlinedButton(child: Text('Abandon'))` that calls `_showAbandonDialog`.
3. Keep `FilledButton('Finish')` unchanged.

**Acceptance Criteria:**

- No Abandon button in the app bar.
- No back arrow in the bottom bar.
- Bottom bar shows `[Abandon]  [Finish]` side by side.
- Tapping Abandon opens the existing confirmation dialog.
- Tapping Finish fires `FinishSession` as before.

**Verify:**

```
flutter analyze lib/screens/active_session_screen.dart
flutter run  # navigate to active session, confirm layout
```
