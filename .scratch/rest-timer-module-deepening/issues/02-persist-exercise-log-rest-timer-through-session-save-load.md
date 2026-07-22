# Issue 02: Persist ExerciseLog Rest Timer through Session save/load

Status: ready-for-agent
Type: AFK

## Parent

`.scratch/rest-timer-module-deepening/PRD.md`

## What to build

Build a thin end-to-end slice where the SessionStore adapter persists and restores the ExerciseLog Rest Timer snapshot for an in-progress Session.

The slice should include the persistence model change needed to round-trip ExerciseLog Rest Timer meaning, plus any upgrade behavior required so previously persisted Sessions still open safely after the schema change.

## Acceptance criteria

- [ ] Saving and loading an in-progress Session preserves each ExerciseLog Rest Timer duration, including Sessions with mixed Exercise defaults.
- [ ] The required persistence migration runs safely, and previously persisted in-progress Sessions open without crashing after upgrade.
- [ ] The behavior is covered with a round-trip test at the SessionStore adapter seam that asserts restored Session meaning, not raw storage details.

## Blocked by

- `.scratch/rest-timer-module-deepening/issues/01-snapshot-effective-rest-timer-into-new-sessions.md`
