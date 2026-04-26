# Session Navigation - Implementation Plan

## Task 1: SessionStatusBar Widget

**Context:** Create the overlay widget. Program name, timer (static initially), Finish/Abandon buttons. No actions wired yet.

**Acceptance Criteria:**

- Widget renders program name, placeholder timer, two buttons
- Height matches AppBar (~56px)
- Background uses `colorScheme.primaryContainer`
- Abandon button wrapped in InkWell for touch target

**Verify:** Create test route, add SessionStatusBar manually, verify layout renders.

---

## Task 2: Overlay Injection

**Context:** Wrap MaterialApp.router with Stack + BlocBuilder<SessionBloc>. Inject SessionStatusBar when SessionActive.

**Acceptance Criteria:**

- Status bar appears on Home screen when session started
- Timer displays correctly (elapsedSeconds)
- Status bar floats above all content
- SafeArea applied to status bar

**Verify:** Start session from ProgramDetail, navigate to Home, verify overlay visible.

---

## Task 3: Hide Overlay on ActiveSessionScreen

**Context:** Status bar should not duplicate the ActiveSessionScreen's native timer/controls.

**Acceptance Criteria:**

- Overlay hidden when current route is `/session`
- Navigate to `/session` → overlay disappears
- Navigate away → overlay reappears

**Verify:** Start session, overlay visible on Home. Navigate to `/session`, overlay gone.

---

## Task 4: Abandon Action + Dialog

**Context:** User taps Abandon → confirmation dialog → emit AbortSession → navigate to `/`.

**Acceptance Criteria:**

- Tap Abandon → AlertDialog appears
- Title: "Abandon Workout?"
- Body: "Your progress will be lost."
- "Go Back" → dismisses dialog
- "Abandon" → emits AbortSession, navigates to `/`

**Verify:** Start session, navigate to Home, tap Abandon, confirm, verify at Home with no overlay.

---

## Task 5: Finish Action

**Context:** User taps Finish → emit FinishSession → navigate to `/session/summary/:id`.

**Acceptance Criteria:**

- Tap Finish → emits FinishSession
- Navigation to SessionSummary
- Session marked completed in DB

**Verify:** Start session, navigate to Home, tap Finish, verify at SessionSummary.

---

## Task 6: Tap to Return to Session

**Context:** Tapping program name area navigates to ActiveSessionScreen.

**Acceptance Criteria:**

- Tapping program name → navigate to `/session`
- If already on `/session`, no-op

**Verify:** Start session, navigate to Home, tap program name, verify at ActiveSessionScreen.

---

## Task 7: Fade Out on SessionSummary

**Context:** When session completes, overlay fades out on SessionSummary.

**Acceptance Criteria:**

- Session completes via status bar Finish
- Overlay fades out over 200ms
- SessionSummary renders cleanly without overlay

**Verify:** Finish session via overlay, verify fade animation, overlay gone on Summary.

---

## Task 8: Start Session While Active Dialog

**Context:** User tries to start new session while one is active.

**Acceptance Criteria:**

- Tap "Start Session" on program while session active → dialog appears
- Dialog text: "You have an active session."
- Options: "Switch to Active", "Finish & Start New", "Abandon & Start New", "Cancel"
- "Switch to Active" → navigate to `/session`
- "Finish & Start New" → complete current, start new
- "Abandon & Start New" → abandon current, start new
- "Cancel" → dismiss

**Verify:** Start session, go to different program, tap Start Session, verify dialog.

---

## Dependency Order

```
Task 1 → Task 2 → Task 3 → Task 4 → Task 5 → Task 6 → Task 7 → Task 8
```

Each task leaves system in working state. Test navigation between tasks.
