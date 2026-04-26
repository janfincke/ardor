# Session Navigation Status Bar

## What

Persistent overlay status bar showing active session info when user navigates away from the session screen. Users can browse programs, check history, or access other features without losing their active session.

## Requirements

### Core Behavior

- Overlay appears at top of every screen when `SessionBloc` is in `SessionActive` state
- Overlay persists across navigation (floats above all content)
- Session continues running (timer ticks) regardless of current screen
- Session data remains editable when returning to ActiveSessionScreen
- System back button navigates normally - no dialog on back press

### Status Bar Contents

- Program name (truncated if long)
- Elapsed time in MM:SS format (bold, monospace)
- "Finish" button - completes session, navigates to summary
- "Abandon" button - discards session, returns to SessionInitial

```
┌─────────────────────────────────────────────────────────────┐
│ [Program Name............]  05:32   [Finish] [Abandon] │
└─────────────────────────────────────────────────────────────┘
```

### Navigation Behavior

- Overlay visible on: Home, ProgramDetail, ProgramEditor, History, HistoryDetail
- Overlay hidden on: ActiveSessionScreen (screen has own timer), fades out on SessionSummary
- Tapping program name area → navigates to `/session` (ActiveSessionScreen)
- When session finishes via status bar → navigate to `/session/summary/:sessionId`
- When session abandons via status bar → navigate to `/`
- System back button navigates normally (no dialog)

### Interaction with ActiveSessionScreen

- ActiveSessionScreen shows its own inline timer + controls
- Overlay hidden when on ActiveSessionScreen (no duplication)
- User can navigate away by pressing back
- ActiveSessionScreen remembers expandedExerciseIds state
- Returning to ActiveSessionScreen restores previous UI state

### Starting New Session While Active

- If user taps "Start Session" on a program while session active, show dialog:
  - "You have an active session. Switch to it, finish it, or abandon it?"
  - Options: "Switch to Active", "Finish & Start New", "Abandon & Start New", "Cancel"

### Dialogs

- **Abandon**: Confirmation dialog
  - Title: "Abandon Workout?"
  - Body: "Your progress will be lost."
  - Buttons: "Go Back", "Abandon"

## Design

### Status Bar Widget (`SessionStatusBar`)

- **Background**: `colorScheme.primaryContainer`
- **Height**: AppBar height (~56px)
- **Layout**: [Program Name] + Timer (center) + [Finish] [Abandon] (right)
- **Abandon button**: InkWell wrapper with explicit padding for touch target
- **Timer**: Updates every second via `Selector` (only rebuilds on elapsedSeconds change)
- **SafeArea**: Wrapped to sit below notch/camera cutout on notched devices

### Implementation Approach

- Wrap `MaterialApp.router` with `BlocBuilder<SessionBloc, SessionState>`
- Use `Stack` to overlay status bar on top of app content
- Use `Selector` for timer to avoid unnecessary rebuilds
- Hide overlay when current route is `/session` (ActiveSessionScreen)
- Fade out overlay when navigating to SessionSummary

### Error States

- Abandon button always available to recover from any error

## Testing Strategy

1. **Session Start → Navigate Away → Return**
   - Start session from ProgramDetail
   - Press back/navigate to Home
   - Verify overlay visible
   - Tap program name → return to ActiveSessionScreen
   - Verify all set progress preserved

2. **Overlay Finish Flow**
   - Active session on Home screen
   - Tap Finish in overlay
   - Verify navigation to SessionSummary
   - Verify session marked completed in DB

3. **Overlay Abandon Flow**
   - Active session on Home screen
   - Tap Abandon → dialog appears
   - Confirm abandon
   - Verify overlay gone, session reset
   - Verify no completed session in DB

4. **Timer Accuracy**
   - Start session, navigate to Home
   - Wait 60 seconds
   - Return to ActiveSessionScreen
   - Verify timer shows ~60 seconds

5. **System Back Button**
   - Start session from ProgramDetail
   - Navigate to Home
   - Press system back
   - Verify navigates to ProgramDetail (no dialog)
   - Overlay still visible

6. **Overlay Hidden on Session Screen**
   - Start session
   - Navigate to Home (overlay visible)
   - Navigate back to ActiveSessionScreen
   - Verify overlay hidden, screen's own timer visible

## Out of Scope

- Auto-restoring session on app restart (separate feature)
- Multiple concurrent sessions (only one session at a time)
- Notification when session running (push notification feature)
- Session idle timeout
