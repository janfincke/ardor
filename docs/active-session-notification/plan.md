# Plan: Active Session Notification

Spec: `docs/active-session-notification/spec.md`

---

## Task 1 — Add dependency and platform permissions

**Context**  
`flutter_local_notifications` is not yet in the project. Android 13+ requires `POST_NOTIFICATIONS` permission declared in the manifest.

**Acceptance Criteria**

- `flutter_local_notifications: ^18.0.0` appears in `pubspec.yaml` `dependencies`.
- `android/app/src/main/AndroidManifest.xml` contains `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>` inside `<manifest>` (not inside `<application>`).
- `flutter pub get` succeeds with no version conflicts.

**Verify**

```bash
cd G:/dev/gym_app/gym-session-tracker
flutter pub get
grep "flutter_local_notifications" pubspec.yaml pubspec.lock
grep "POST_NOTIFICATIONS" android/app/src/main/AndroidManifest.xml
```

---

## Task 2 — Implement `NotificationService`

**Context**  
New singleton service that wraps `FlutterLocalNotificationsPlugin`. All notification logic lives here; no notification code elsewhere. `rootNavigatorKey` is exported from `lib/router.dart` and used for tap navigation.

**Acceptance Criteria**

- `lib/services/notification_service.dart` exists and exports `NotificationService`.
- `lib/services/services.dart` barrel file exports `NotificationService`.
- `init()` initialises the plugin with Android channel `id='active_session'`, `name='Active Session'`, `importance=Importance.low` (no sound/vibration), and iOS defaults. Registers `onDidReceiveNotificationResponse` callback.
- `showSessionNotification({required String programName, required String elapsed})` calls `plugin.show` with:
  - id = `1`
  - title = `programName`
  - body = `'Active • $elapsed'`
  - Android details: `ongoing: true`, `autoCancel: false`, `channelId: 'active_session'`, `importance: Importance.low`, `priority: Priority.low`
  - iOS details: `presentSound: false`, `presentBadge: false`
  - payload = `'navigate:/session'`
- `updateSessionNotification` delegates to `showSessionNotification` (same ID = in-place update).
- `dismissSessionNotification()` calls `plugin.cancel(1)`.
- Tap callback: when payload == `'navigate:/session'`, pushes `/session` via `rootNavigatorKey.currentContext` using GoRouter `context.push`. Does nothing if context is null.
- If the plugin `show`/`cancel` call throws, the error is caught and silently swallowed (no crash).

**Verify**  
File compiles: `flutter analyze lib/services/notification_service.dart` — no errors.

---

## Task 3 — Unit-test `NotificationService`

**Context**  
Mock `FlutterLocalNotificationsPlugin` via mocktail. Tests live in `test/services/notification_service_test.dart`. The service must accept an injected plugin instance to enable mocking.

**Acceptance Criteria**

- Constructor accepts optional `FlutterLocalNotificationsPlugin? plugin` parameter; defaults to real singleton when null.
- `test/services/notification_service_test.dart` covers:
  1. `showSessionNotification` → `plugin.show` called with id=1, title=programName, body containing `'Active •'` and the elapsed string.
  2. `dismissSessionNotification` → `plugin.cancel(1)` called.
  3. `showSessionNotification` when `plugin.show` throws → no exception propagates.

**Verify**

```bash
cd G:/dev/gym_app/gym-session-tracker
flutter test test/services/notification_service_test.dart
```

All tests pass.

---

## Task 4 — Integrate listener in `main.dart`

**Context**  
`main.dart` already wraps the app in `MultiBlocProvider` with `SessionBloc`. A `BlocListener` must react to session state changes and drive `NotificationService`. The listener tracks last-notified minute to avoid calling the plugin on every 1-second tick.

**Acceptance Criteria**

- `NotificationService().init()` is called in `main()` before `runApp`, after `WidgetsFlutterBinding.ensureInitialized()`.
- A `BlocListener<SessionBloc, SessionState>` is added to `_GymTrackerAppState.build`, wrapping the existing `BlocBuilder<ThemeBloc, …>` subtree (or as a sibling inside `MultiBlocProvider.child`).
- Listener logic:
  - State is `SessionActive` → call `NotificationService().showSessionNotification` or `updateSessionNotification`. Only call when `elapsedSeconds ~/ 60` differs from the last-notified minute (stored as `int _lastNotifiedMinute = -1` in `_GymTrackerAppState`). Reset `_lastNotifiedMinute = -1` on any non-active transition.
  - State is anything other than `SessionActive` → call `NotificationService().dismissSessionNotification()`.
- No notification calls are made outside the `BlocListener` (the listener is the single integration point).
- App compiles and hot-restarts without error.

**Verify**

```bash
flutter analyze lib/main.dart
flutter run   # start session → notification appears; finish/abandon → dismissed
```

---

## Task 5 — Widget-test the `BlocListener` integration

**Context**  
Tests live in `test/` alongside existing bloc tests. Pump `GymTrackerApp` (or a minimal wrapper with `SessionBloc`) and drive state transitions via the bloc; assert `NotificationService` methods are called correctly. Inject a mock `NotificationService` to avoid real plugin calls.

**Acceptance Criteria**  
`test/services/notification_listener_test.dart` (or `test/widget/session_notification_test.dart`) covers:

1. `SessionActive` emitted → `showSessionNotification` called with correct `programName` and `elapsed`.
2. Second `SessionActive` emitted with same minute → `updateSessionNotification` NOT called again.
3. Second `SessionActive` emitted with next minute → `updateSessionNotification` called.
4. `SessionInitial` after `SessionActive` → `dismissSessionNotification` called.
5. `SessionCompleted` after `SessionActive` → `dismissSessionNotification` called.

**Verify**

```bash
cd G:/dev/gym_app/gym-session-tracker
flutter test test/services/
```

All tests pass.

---

## Dependency Order

```
Task 1 → Task 2 → Task 3
                → Task 4 → Task 5
```

Tasks 3 and 4 are independent once Task 2 is done. Task 5 requires Task 4.
