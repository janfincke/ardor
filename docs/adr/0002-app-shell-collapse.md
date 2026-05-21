# ADR 0002: App Shell Collapse

## Status

Accepted

## Context

`_GymTrackerAppState` accumulated 12 concerns in one State class: theme lifecycle, router creation, notification service init, notification tap subscription, session-notification guard state, rest-over guard state, overlay finish/abandon guard state, Stack overlay layout, finish dialog logic, abandon dialog logic, and route-awareness. Adding any new concern meant adding another field and guard boolean to the same class.

We decided to extract two deep modules:

- **SessionOverlay** — a BLoC that owns overlay visibility, route-awareness via `RouteChanged` events, finish/abandon dialog cascades, and error recovery via `OverlayError` state.
- **NotificationBridge** — a plain coordinator class (not a BLoC, not a Widget) that subscribes to `SessionBloc` state changes and translates them into `NotificationService` calls, plus owns the notification-tap→navigate flow.

The shell (`_GymTrackerAppState`) retains only `MultiBlocProvider` wiring, `MaterialApp.router`, a `Stack` positioning `SessionOverlay`, and a late-initialized `NotificationBridge` field.

## Decision

### SessionOverlay is a BLoC, not a Widget

Keeping everything in the BLoC pattern the codebase already uses. Route-awareness comes via `RouteChanged(String path)` events dispatched from a thin widget that subscribes to `GoRouter.routerDelegate`. The BLoC does navigation directly (injected `GoRouter`), not via emitted nav states.

### NotificationBridge is a coordinator, not a BLoC

No UI to render — BLoC ceremony would add state classes and events for what amounts to "call showNotification()". Plain class with `init()` / `dispose()`.

### Finish/abandon duplication with ActiveSessionScreen stays split

ActiveSessionScreen keeps its own finish and abandon dialogs. Collapsing those is a separate refactor (Candidate #2).

### Error handling for finish failures

When `SessionStore.save()` fails during a finish operation, `SessionOverlayBloc` emits `OverlayError` with a retry action. The widget renders a SnackBar. Previously the error was silently swallowed — guard booleans reset, no user feedback.

## Consequences

- **Positive:** Three modules replace one shallow State class. Each has its own test surface. `SessionOverlayBloc` can be tested without a real router or widget tree. `NotificationBridge` can be tested with fake services.
- **Positive:** Finish-error UX gains a retry path instead of silent failure.
- **Negative:** `_GymTrackerAppState` gains a late-initialized field (`NotificationBridge`), which is less pure than BlocProvider-managed lifecycle. The `RouteChanged` event pattern adds a thin widget whose only job is to bridge `GoRouter.routerDelegate` listenability into BLoC events.
