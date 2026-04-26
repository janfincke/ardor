# Home Quick Start

## What

Add quick action buttons to program cards on home screen, enabling users to start a workout session or jump directly into program editor without navigating to program detail first.

## Context

Current flow requires 2 taps to start: Home → Program Detail → Start Session. Users want single-tap access for common actions.

## Design

### Option A: Right-side action icons
Each program card shows tap-to-expand behavior. Two icon buttons appear in trailing position:
- **Play icon** (green) → Start session immediately
- **Edit icon** (grey) → Open program editor

### Option B: Long-press context menu
Tap card = navigate to detail (existing). Long-press = show bottom sheet with "Start Session" and "Edit Program" options.

## Decision

Option A (right-side icons). Simpler UX. No discoverability issue since program cards already show tap-to-expand pattern via chevron.

## Behavior

### Start Session
- Tap play icon → navigate to `/session/:programId`
- If program has no exercises → show SnackBar "Add exercises first" (no navigation)
- Same session logic as ProgramDetailScreen "Start" button

### Edit Program  
- Tap edit icon → navigate to `/program/edit/:programId`
- Same as ProgramDetailScreen edit button

### Empty State
- "Create Program" button only (no quick-start icons needed)

## Technical Approach

- Add `trailing` Row with IconButtons to `_ProgramListTile`
- Check `program.exercises.isEmpty` before enabling Start button
- Edit button always enabled
- Use `context.push()` for navigation (matches existing pattern)

## Out of Scope

- Multiple selection for batch start
- Timer/widget on home screen
- Recent/suggested programs section
