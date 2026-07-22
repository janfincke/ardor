# PRD: Deepen the Rest Timer module

Status: ready-for-agent
Published: 2026-06-05
Source: architecture review candidate #1

## Problem Statement

As a gym user, I expect the Rest Timer for each Exercise in a Session to keep the same meaning from the moment I start the Session until I finish it. If an Exercise uses the global default, that default should be resolved once. If an Exercise uses its own Rest Timer, that choice should stay attached to that Exercise. If I background the app, return later, or resume an in-progress Session, the active Rest Timer and each Exercise's future Rest Timer should still be correct.

Today the Rest Timer meaning is spread across multiple modules and adapters. That makes the behavior fragile at the seams between Program defaults, Session state, Session persistence, NotificationBridge, and the Session screen. The biggest user-facing risk is that an in-progress Session can lose per-Exercise Rest Timer intent after save/load, causing resumed Sessions to behave differently from the Session the user originally started.

## Solution

Deepen the Rest Timer module so one interface owns Rest Timer meaning across Session creation, active countdown state, SetLog history, Session persistence, and Session restore.

From the user's perspective:

- each Exercise in a Session keeps the right Rest Timer duration
- the active Rest Timer survives backgrounding and restore without changing meaning
- temporary Rest Timer adjustments affect only the current countdown
- the next completed set resets to the Exercise's Rest Timer default
- rest-expired notifications and on-screen countdowns stay in sync because they read the same Session-side state

## User Stories

1. As a gym user, I want each Exercise in a Session to carry its own Rest Timer default, so that different movements keep the right pacing.
2. As a gym user, I want a new Session to snapshot the effective Rest Timer for every Exercise, so that later settings changes do not rewrite the Session I already started.
3. As a gym user, I want the global default Rest Timer to apply only when an Exercise uses the default, so that Program behavior is predictable.
4. As a gym user, I want a custom Exercise Rest Timer to survive Session save and load, so that resuming a Session does not silently change my pacing.
5. As a gym user, I want the active Rest Timer to persist through backgrounding and app restarts, so that I can lock my phone during rest.
6. As a gym user, I want the active Rest Timer to reopen with the correct remaining time, so that I can trust the countdown after returning.
7. As a gym user, I want completing a SetLog to start the next Rest Timer automatically, so that I do not need extra taps.
8. As a gym user, I want temporarily adjusting the active Rest Timer to affect only the current rest period, so that my Exercise default stays intact.
9. As a gym user, I want the next completed set to reset the active Rest Timer to the Exercise's default duration, so that temporary overrides do not leak forward.
10. As a gym user, I want skipping the Rest Timer to clear only the active countdown, so that the next Rest Timer still uses the correct Exercise default.
11. As a gym user, I want undoing a completed set to clear the active Rest Timer predictably, so that the Session returns to a sensible state.
12. As a gym user, I want actual rest between sets recorded on the next SetLog, so that my Session history remains accurate.
13. As a gym user, I want a Session with mixed short-rest and long-rest Exercises to behave correctly across the whole workout, so that I can trust the app for circuits and heavy lifts alike.
14. As a gym user, I want the Session screen and SessionOverlay to agree on Rest Timer state, so that navigation never changes what the timer means.
15. As a gym user, I want NotificationBridge to treat the Rest Timer as the same countdown I see in the Session screen, so that notifications match the live Session.
16. As a gym user, I want rest-expired alerts only when the countdown has actually expired, so that notifications are trustworthy.
17. As a gym user, I want finishing or abandoning a Session to end the active Rest Timer cleanly, so that no stale countdown survives after the workout ends.
18. As a gym user, I want Session summary and history to remain stable after this change, so that reliability improvements do not alter completed workout stats.
19. As a gym user, I want an in-progress Session created before this change to open safely after upgrade, so that the app does not strand my current workout.
20. As a gym user, I want changing the global default Rest Timer in Settings to affect new Sessions only, so that my current Session remains stable.
21. As a gym user, I want Exercise Rest Timer choices made in Program editing to remain meaningful after I start a Session, so that the Session reflects the Program I started from.
22. As a maintainer, I want Rest Timer rules concentrated in one module, so that fixes happen in one place.
23. As a maintainer, I want the Rest Timer interface to express domain meaning instead of raw timer primitives scattered across callers, so that the codebase is easier to navigate.
24. As a maintainer, I want the SessionStore adapter to persist the same Rest Timer meaning that the Session module uses in memory, so that persistence is not a leak across the seam.
25. As a maintainer, I want the highest test seam to cover Rest Timer behavior through Session workflow, so that tests catch orchestration bugs instead of only pure-function math.
26. As an AFK agent, I want one deep Rest Timer module with one clear interface, so that implementation and future changes have high locality.
27. As an AFK agent, I want to add or change Rest Timer behavior without editing screens, notifications, settings, and persistence in parallel, so that change cost stays low.
28. As a future contributor, I want ADR 0001 to remain true in code as well as prose, so that architecture decisions and runtime behavior stay aligned.
29. As a future contributor, I want any legacy upgrade fallback isolated to the persistence adapter, so that backward-compatibility logic does not leak into the main Session workflow.
30. As a test author, I want one round-trip test proving mixed Exercise Rest Timer values survive save/load, so that the highest-risk regression has a direct safeguard.

## Implementation Decisions

- The feature is an architectural deepening of the Rest Timer module, not a new user-facing workflow. The goal is consistent Session behavior and concentrated Rest Timer rules.
- ADR 0001 remains accepted. The active Rest Timer stays on Session, historical actual rest stays on SetLog, the default rest duration still originates from Exercise, and the Rest Timer remains advisory rather than gated.
- The deepened Rest Timer module should own five responsibilities behind one interface: resolving effective Exercise rest duration, starting the active Rest Timer after set completion, clearing or adjusting the active Rest Timer, recording actual rest on SetLog, and restoring the same Rest Timer meaning after Session save/load.
- Existing highest seams should be preferred over new seams. The current Session workflow seam is the highest in-process seam and should remain the main caller-facing place where Rest Timer behavior is exercised.
- The SessionStore adapter must persist the Exercise-side Rest Timer snapshot for each ExerciseLog, or an equivalent representation that preserves identical restored behavior. This closes the current gap where save/load keeps Session-side active Rest Timer fields but loses future Exercise-specific Rest Timer behavior.
- Resolving the global default Rest Timer should happen when a Session is created from a Program. Restored Sessions should not re-read Settings to infer Exercise rest duration.
- Temporary Rest Timer adjustment remains Session-scoped. Adjusting the active countdown changes only the current active Rest Timer and must not rewrite the ExerciseLog default for future sets.
- Completing the next set after an adjusted Rest Timer must reset the active Rest Timer back to the ExerciseLog default.
- Clearing the active Rest Timer must happen behind the deepened Rest Timer module. Callers should not manually rebuild Session values just to null out Rest Timer fields.
- NotificationBridge should keep reading Session-derived Rest Timer state through its existing observer role. This PRD does not make NotificationBridge responsible for resolving Exercise defaults.
- SessionOverlay ownership, finish/abandon ownership, and Session lifecycle duplication are out of scope unless a small change is strictly required to keep Rest Timer behavior consistent. Candidate #2 remains a separate piece of work.
- The persistence model needs a schema change so the SessionStore adapter can round-trip ExerciseLog Rest Timer meaning. A database migration is required.
- For Sessions persisted before the new ExerciseLog Rest Timer data exists, any compatibility fallback should live only in the persistence adapter. Prefer best-effort restoration there rather than spreading legacy checks across the Session workflow.
- The implementation should preserve current user-visible Rest Timer interactions unless a small correction is needed for consistency. This PRD is about leverage and locality, not a UI redesign.

## Testing Decisions

- A good test crosses the highest useful seam and asserts external behavior only. It should prove what the user or caller can observe, not how the implementation happens to arrange helper modules internally.
- The primary test seam should be the Session workflow seam. Tests at that seam should cover Session creation, set completion, rest adjustment, skip, undo, restore, and finish behavior end to end from the caller's perspective.
- The persistence seam should be tested through the SessionStore adapter with real round-trip behavior. The highest-risk test is a Session containing multiple ExerciseLog values with different Rest Timer durations and an active Rest Timer that must survive save/load without losing meaning.
- The NotificationBridge seam should be regression-tested to prove rest-expired behavior still follows restored Session state and does not need to learn Exercise default logic.
- Rest Timer display modules should keep focused display tests only. They should verify rendered countdown and control behavior, not persistence rules.
- Settings integration should be tested only where it affects externally visible Session creation behavior. The important assertion is that a new Session snapshots the effective Rest Timer correctly.
- If a new Rest Timer seam is introduced, it should only receive direct tests for behavior that cannot be reached cleanly through the existing Session workflow seam.
- Prior art already exists in the codebase for the desired test styles: Session workflow tests, Session factory tests, NotificationBridge tests, Rest Timer display tests, repository tests, and a widget regression test around active Session navigation during Rest Timer interactions.
- New tests should cover at least these cases:
- starting a Session snapshots mixed Exercise Rest Timer defaults correctly
- saving and loading a Session preserves each ExerciseLog Rest Timer duration
- resuming a Session preserves the active Rest Timer remaining time semantics
- adjusting an active Rest Timer affects only the current countdown
- completing the next set after an adjustment resets to the ExerciseLog default
- skipping rest clears only the active Rest Timer
- undoing a completed set clears active Rest Timer state predictably
- a rest-expired notification still fires only when the restored Session indicates rest is over
- a legacy Session created before the new persistence shape restores safely if compatibility behavior is required

## Out of Scope

- A visual redesign of the Rest Timer UI, including new collapsed or expanded presentations
- Replacing the current Rest Timer controls with a new countdown package
- Reworking Session lifecycle ownership, finish/abandon ownership, or SessionOverlay ownership beyond what this change strictly requires
- Changing the advisory nature of the Rest Timer to a gated workflow
- New analytics or history surfaces for historical rest data
- New Program editing flows for Rest Timer beyond preserving existing meaning correctly
- Cloud sync, export/import, wearable behavior, sound design, or haptic redesign

## Further Notes

- This PRD uses the existing domain vocabulary: Program, Exercise, Session, ExerciseLog, SetLog, Rest Timer, SessionOverlay, and NotificationBridge.
- This PRD assumes the preferred testing seams are the existing Session workflow seam, the SessionStore adapter seam, the NotificationBridge seam, and the existing Rest Timer display seams. New seams should be added only if the current seams cannot express the behavior cleanly.
- The highest leverage change is to make the Rest Timer module deep enough that maintainers stop chasing behavior across multiple shallow modules.
- The expected user-visible outcome is reliability and consistency, not a deliberately changed workflow.
