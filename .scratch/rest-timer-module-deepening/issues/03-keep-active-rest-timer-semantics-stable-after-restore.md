# Issue 03: Keep active Rest Timer semantics stable after restore

Status: ready-for-agent
Type: AFK

## Parent

`.scratch/rest-timer-module-deepening/PRD.md`

## What to build

Build a thin end-to-end slice where an in-progress Session with an active Rest Timer restores with the same live countdown meaning the user had before backgrounding or reopening the app.

The slice should cover Session restore, Session-derived countdown behavior, and the Session screen / SessionOverlay path that reads the active Rest Timer. The goal is that reopening the Session does not silently change what the current Rest Timer means.

## Acceptance criteria

- [ ] Restoring an in-progress Session with an active Rest Timer preserves the correct remaining-time semantics derived from Session state.
- [ ] The Session screen and SessionOverlay continue to agree on the active Rest Timer state after restore.
- [ ] The behavior is covered through Session workflow tests or adjacent integration tests that assert observable countdown behavior after restore.

## Blocked by

- `.scratch/rest-timer-module-deepening/issues/02-persist-exercise-log-rest-timer-through-session-save-load.md`
