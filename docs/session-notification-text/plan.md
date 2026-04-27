# Plan: Session Notification Text Refactor

Replace the live elapsed-time timer in the active-session notification with static text: `"Tap to return to the active workout session"`. Remove the per-minute update logic since the body no longer changes.

---

## Task 1 — Simplify notification body and listener logic

**Context**  
`NotificationService` currently accepts `elapsed` and builds body `'Active • $elapsed'`. The `BlocListener` in `main.dart` tracks `_lastNotifiedMinute` to throttle plugin calls to once per minute. Both are unnecessary when the body is static.

**Acceptance Criteria**

- `lib/services/notification_service.dart`:
  - `showSessionNotification` signature reduced to `{required String programName}` only; `elapsed` parameter removed.
  - Body text changed to `'Tap to return to the active workout session'`.
  - `updateSessionNotification` removed (or made private and unused externally).
- `lib/main.dart`:
  - `_lastNotifiedMinute` field removed from `_GymTrackerAppState`.
  - `_sessionNotificationActive` still guards show/dismiss, but minute comparison logic deleted.
  - `BlocListener` calls `showSessionNotification` once when entering `SessionActive`, and `dismissSessionNotification` when leaving it. No calls to `updateSessionNotification`.
- `test/services/notification_service_test.dart`:
  - Remove `elapsed` argument from all `showSessionNotification` calls.
  - Update body assertion to expect `'Tap to return to the active workout session'`.
  - Remove `updateSessionNotification` test group.
- `test/services/notification_listener_test.dart`:
  - Update `showSessionNotification` stubs/assertions to use the new signature (no `elapsed`).
  - Remove test that asserts per-minute update behavior (`updateSessionNotification` no longer called).
  - Keep tests: show on `SessionActive`, dismiss on `SessionInitial` / `SessionCompleted`.

**Verify**

```bash
cd G:/dev/gym_app/gym-session-tracker
flutter analyze lib/services/notification_service.dart lib/main.dart
flutter test test/services/notification_service_test.dart test/services/notification_listener_test.dart
```

All analyze checks pass and all tests pass.

---

## Dependency Order

Single task — no dependencies.
