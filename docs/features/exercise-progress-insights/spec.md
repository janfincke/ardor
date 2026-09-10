# Exercise Progress Insights

## What

Add lightweight progress snapshots for each Exercise so users can see whether they are improving without manually comparing old Sessions.

## Context

Ardor already stores rich Session history, but the current history flow is session-first. A user who wants to answer "Did I lift more than last time?" has to open multiple history entries and compare SetLogs by hand.

## Design

### Entry Points

#### Program Detail
- Show a compact "Progress" section beneath each Exercise
- Surface the most recent completed Session for that Exercise
- Surface the best completed set for that Exercise

#### Session Summary
- Highlight Exercises that exceeded the previous best completed set
- Show a simple badge like "New best set"

### Snapshot Contents

For each Exercise:
- **Last performed** date
- **Last result** using the heaviest completed set, formatted as weight × reps
- **Best result** using the heaviest completed set, with reps as tiebreaker
- **Trend** label: Up, Flat, or Down compared with the previous completed Session for that Exercise

## Behavior

- Only completed Sessions count toward progress insights
- If an Exercise has never appeared in a completed Session, show "No history yet"
- Deleted Programs do not remove historical Exercise insights if the Session data still exists
- Trend compares the latest completed Session against the prior completed Session for the same Exercise name
- Session Summary only shows a "New best set" badge when the current Session exceeds the prior best, not when it merely ties it

## Technical Approach

- Add a read model in the session store that aggregates completed Session history by Exercise name
- Reuse existing Session, ExerciseLog, and SetLog data; no schema change needed
- Keep the first version read-only; no editing or manual record management
- Centralize best-set comparison logic so Program Detail and Session Summary use the same rules

## Out of Scope

- Charts or long-term analytics dashboards
- Progressive overload recommendations or generated next-session targets
- Bodyweight, notes, or subjective effort tracking
- Cross-device sync
