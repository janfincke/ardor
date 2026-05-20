# ADR 0001: Rest Timer Persistence Model

## Status

Accepted

## Context

Rest timers between sets were explicitly out of scope in the original spec. When bringing them in, we had to decide:

1. **Where does the countdown state live?** In-memory only would lose the timer on app backgrounding or kill. Users frequently lock their phones during rest.
2. **Where is the default duration configured?** Global setting, per-exercise, or hardcoded?
3. **Do we record historical rest data?** Live countdown only, or persist `actualRestSeconds` per set for future analytics?

## Decision

### Persist active rest timer on `Session`

Store `restStartedAt` and `restDurationSeconds` directly on the `Session` aggregate. This mirrors the existing session-resilience architecture (elapsed time derived from `startedAt`), so the rest timer survives app kills and backgrounding without extra complexity.

### Default rest duration lives on `Exercise` (JSON-only for now)

Add `restDurationSeconds` to `Exercise` with a default of 90s. It serializes into the existing `programs.exercises_json` blob, so no DB migration is needed for programs. A future settings screen can edit this per-exercise.

### Historical rest tracking on `SetLog`

Add `actualRestSeconds` to `SetLog`. When set N is completed, if a rest timer was active (from set N-1), the elapsed rest time is calculated and stored on set N. This costs one integer column but enables future analytics like "average rest time" without a painful migration.

### Advisory, not gated

The rest timer is purely advisory. Users can complete the next set, skip the timer, or adjust duration at any time. The UI shows a banner with countdown, +/- controls, and a skip button.

## Consequences

- **Positive:** Rest timer behaves correctly across app backgrounding and kills. Future analytics are possible. Per-exercise defaults are forward-compatible.
- **Negative:** `Session` and `SetLog` models grew two new fields. `Session.copyWith` cannot clear nullable fields to `null` (a pre-existing pattern limitation), so `SessionEngine` constructs new `Session` instances directly when clearing rest state.
- **Migration:** DB version bumped from 1 to 2. Three `ALTER TABLE` statements added via `onUpgrade`.
