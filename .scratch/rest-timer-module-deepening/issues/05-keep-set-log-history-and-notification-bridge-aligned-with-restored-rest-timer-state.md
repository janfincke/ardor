# Issue 05: Keep SetLog history and NotificationBridge aligned with restored Rest Timer state

Status: ready-for-agent
Type: AFK

## Parent

`.scratch/rest-timer-module-deepening/PRD.md`

## What to build

Build a thin end-to-end slice where SetLog historical rest recording and NotificationBridge rest-expired behavior stay aligned with the deepened Rest Timer meaning, including after Session restore.

The slice should prove that completed sets still record actual rest correctly and that NotificationBridge continues to raise rest-expired behavior only when the restored Session state says the Rest Timer is actually over.

## Acceptance criteria

- [ ] Completing sets still records actual rest on the next SetLog using the deepened Rest Timer behavior.
- [ ] NotificationBridge rest-expired behavior remains correct for restored in-progress Sessions and does not need its own Exercise default-resolution logic.
- [ ] Session summary and history remain stable after these changes, with regression coverage for the observable Rest Timer and notification behavior.

## Blocked by

- `.scratch/rest-timer-module-deepening/issues/03-keep-active-rest-timer-semantics-stable-after-restore.md`
- `.scratch/rest-timer-module-deepening/issues/04-confine-temporary-rest-timer-adjustments-to-the-current-countdown.md`
