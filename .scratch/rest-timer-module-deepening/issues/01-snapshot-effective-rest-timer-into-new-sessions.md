# Issue 01: Snapshot effective Rest Timer into new Sessions

Status: ready-for-agent
Type: AFK

## Parent

`.scratch/rest-timer-module-deepening/PRD.md`

## What to build

Build a thin end-to-end slice where starting a Session snapshots the effective Rest Timer for every Exercise into that Session, so the Session no longer depends on later Settings changes or repeated default-resolution logic.

The slice should prove that a Program containing a mix of Exercises using the global default and Exercises using custom Rest Timer durations produces a Session whose ExerciseLog values already carry the correct Rest Timer meaning from the moment the Session starts.

## Acceptance criteria

- [ ] Starting a Session from a Program with mixed Exercise Rest Timer configurations produces ExerciseLog values with the correct effective Rest Timer durations.
- [ ] Changing the global default Rest Timer after the Session starts does not change the already-created Session's ExerciseLog Rest Timer meaning.
- [ ] The behavior is covered at the Session workflow seam, with tests asserting external Session behavior rather than helper-module internals.

## Blocked by

None - can start immediately
