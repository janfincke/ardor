# Plan: Exercise Progress Insights

## Task 1: Add exercise progress query support

### Context

The repository already persists completed Sessions with ExerciseLogs and SetLogs. The first implementation needs a dedicated query that can derive recent and best performance per Exercise without changing the write path.

### Acceptance Criteria

1. Session storage exposes a read-only way to fetch progress snapshots by Exercise
2. Snapshot data includes last performed date, last result, best result, and trend basis
3. Only completed Sessions contribute to the snapshot
4. No database migration is introduced

### Verify

```bash
flutter test
```

---

## Task 2: Show progress on Program Detail

### Context

Program Detail is the best pre-workout decision point. Users can review an Exercise before starting a Session, so progress information belongs close to the existing Exercise list.

### Acceptance Criteria

1. Each Exercise can show a compact progress summary
2. Exercises with no history show a clear empty state
3. The layout remains readable for longer program names and multiple exercises
4. Existing start-session behavior remains unchanged

### Verify

```bash
flutter test
```

---

## Task 3: Highlight new bests in Session Summary

### Context

Session Summary is the right place to celebrate progress immediately after finishing a Session. It should reuse the same comparison rules as the Program Detail progress snapshot.

### Acceptance Criteria

1. Session Summary shows a visible badge for Exercises that set a new best completed set
2. Tied bests do not show as new bests
3. Badge logic uses the same comparison helper as the progress snapshot
4. Existing summary stats remain intact

### Verify

```bash
flutter test
```
