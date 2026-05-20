# Gym Session Tracker — Domain Glossary

## Program

A user-defined workout template containing an ordered list of exercises.

## Exercise

A movement within a program. Contains a name, ordered sets, and a default rest duration.

## ExerciseSet

A target configuration for one set within an exercise: reps and optional weight.

## Session

A live or completed workout instance derived from a program. Tracks elapsed time, exercise logs, and an optional active rest timer.

## ExerciseLog

The session-side record of an exercise. Mirrors the program exercise but tracks actual set logs.

## SetLog

The record of a single performed set within a session. Tracks target/actual reps and weight, completion status, and actual rest duration before the set.

## Rest Timer

A countdown that starts automatically when a set is marked complete. Persists across app backgrounding. Advisory — the user can skip or override it at any time.
