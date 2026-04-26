# Plan: Home Quick Start

## Task 1: Add quick action icons to program card

### Context

Modify `_ProgramListTile` in `home_screen.dart` to add start/edit action buttons. Current trailing is just a chevron. New trailing will be a Row containing play button (start session) and edit button.

### Acceptance Criteria

1. Each program card shows two icon buttons on the right side:
   - Play icon (green, `Icons.play_arrow`) - starts session
   - Edit icon (grey, `Icons.edit`) - opens editor
2. Play button disabled (greyed, non-interactive) when program has no exercises
3. Edit button always enabled
4. Tapping play navigates to `/session/:programId` if exercises exist
5. Tapping play shows SnackBar "Add exercises first" if no exercises (no navigation)
6. Tapping edit navigates to `/program/edit/:programId`
7. Cards without exercises still display both buttons (edit useful for adding exercises)

### Verify

```bash
# Start app, create empty program, verify play button disabled
# Create program with exercise, verify play button enabled
# Tap play → verify navigation to active session screen
# Tap edit → verify navigation to program editor
```

---

## Task 2: Verify empty state unchanged

### Context

Home screen empty state (no programs yet) should still show only "Create Program" button. No quick-start icons should appear there since there's no program to act on.

### Acceptance Criteria

1. When `state.programs.isEmpty`, only "Create Program" button displayed
2. No visible placeholders or disabled buttons for quick-start actions
3. Empty state matches current behavior

### Verify

```bash
# Delete all programs (or fresh install)
# Verify empty state shows only icon + text + "Create Program" button
```
