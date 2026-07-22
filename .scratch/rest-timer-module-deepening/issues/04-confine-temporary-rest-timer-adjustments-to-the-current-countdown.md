# Issue 04: Confine temporary Rest Timer adjustments to the current countdown

Status: ready-for-agent
Type: AFK

## Parent

`.scratch/rest-timer-module-deepening/PRD.md`

## What to build

Build a thin end-to-end slice where adjusting, skipping, or undoing the active Rest Timer changes only the current countdown state and never rewrites the ExerciseLog Rest Timer default for future sets.

The slice should prove the full user path: complete a set, adjust the active Rest Timer, optionally skip or undo, then complete the next set and observe that the next Rest Timer resets to the ExerciseLog default rather than carrying forward the temporary override.

## Acceptance criteria

- [ ] Adjusting the active Rest Timer affects only the current countdown and does not mutate the ExerciseLog Rest Timer default.
- [ ] Skipping rest or undoing a completed set clears active Rest Timer state predictably without corrupting future Exercise rest behavior.
- [ ] Completing the next set after an adjustment resets the active Rest Timer to the ExerciseLog default, and that behavior is covered at the Session workflow seam.

## Blocked by

- `.scratch/rest-timer-module-deepening/issues/02-persist-exercise-log-rest-timer-through-session-save-load.md`
