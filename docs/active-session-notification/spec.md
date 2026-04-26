# Spec: Active Session Notification

## What

Show a persistent OS-level notification while a gym session is in progress. The notification displays the program name and elapsed time (live ticker). Tapping it brings the user back to the active session screen. The notification is dismissed automatically when the session is finished or abandoned.

## Requirements

1. Notification appears when a `SessionActive` state is entered (new session started or in-progress session restored on app launch).
2. Notification shows:
   - **Title**: program name (e.g. "Push Day")
   - **Body**: elapsed time formatted as `MM:SS` (e.g. `"Active • 12:34"`)
3. Elapsed time updates every 60 seconds (battery-friendly; not every second).
4. Tapping the notification navigates to `/session` inside the app.
5. Notification is dismissed when `SessionCompleted`, `SessionInitial` (reset), or `AbortSession` transitions occur — i.e. whenever the session is no longer active.
6. Notification is **not** shown while the user is on the `/session` screen (app is in foreground on that screen). It **is** shown when the app is backgrounded or on any other screen.
   - **Assumption**: simplest correct default — always show the notification while `SessionActive`, regardless of foreground/screen. This avoids the complexity of foreground detection and is consistent with how workout trackers (e.g. Nike Run Club) behave. Revisit if it becomes annoying.
7. Only one notification slot is used (update in place via fixed notification ID).
8. Requires runtime permission on Android 13+ (`POST_NOTIFICATIONS`). If denied, the feature is silently skipped — no crash, no forced prompt.

## Design

### Package

Add `flutter_local_notifications: ^18.x` to `pubspec.yaml`. No background service needed — the notification is purely informational; the timer lives in `SessionBloc` inside the app process.

### New file: `lib/services/notification_service.dart`

Singleton service with:

```dart
class NotificationService {
  static const int _sessionNotificationId = 1;

  Future<void> init();                        // call once in main()
  Future<void> showSessionNotification({required String programName, required String elapsed});
  Future<void> updateSessionNotification({required String programName, required String elapsed});
  Future<void> dismissSessionNotification();
  Future<bool> requestPermission();           // Android 13+
}
```

- `init()` initialises the plugin, requests permission on Android 13+.
- Android: `AndroidNotificationDetails` with `ongoing: true`, `autoCancel: false`, `channelId: 'active_session'`, priority `high`, no sound.
- iOS: `DarwinNotificationDetails` with no sound, no badge change.
- On-tap payload: `'navigate:/session'`.

### Integration: `main.dart`

- Call `NotificationService().init()` before `runApp`.
- Add a `BlocListener<SessionBloc, SessionState>` wrapping the app root (or inside `_GymTrackerAppState.build`):
  - `SessionActive` → `showSessionNotification` (or update if already showing)
  - Anything else → `dismissSessionNotification`

### Timer update

`SessionBloc` emits `SessionActive` every second (`TickTimer`). The `BlocListener` fires on every state change but we only call `updateSessionNotification` when the elapsed minutes change (compare `elapsedSeconds ~/ 60`). Store last-notified minute in listener state to avoid a plugin call every second.

### Android manifest

Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
```

### iOS

No `Info.plist` key needed for local notifications in `flutter_local_notifications` >= 16. The plugin handles it internally.

### Tap handling

In `NotificationService.init()`, configure `onDidReceiveNotificationResponse` callback. When payload is `'navigate:/session'`, call `rootNavigatorKey.currentContext` and push `/session` via `GoRouter`. `rootNavigatorKey` is already exported from `router.dart`.

## Testing Strategy

- Unit: `NotificationService` — mock `FlutterLocalNotificationsPlugin`, verify `show` called with correct channel/id/title/body on `showSessionNotification`, verify `cancel` called on `dismiss`.
- Widget/BlocListener: verify listener calls `showSessionNotification` on `SessionActive` transition, `dismissSessionNotification` on `SessionInitial`/`SessionCompleted`.
- Manual: start session → notification appears → wait 1 min → body updates → tap notification → navigates to session screen → finish session → notification gone.

## Out of Scope

- Foreground service / persistent notification on Android (not needed — timer is in-process).
- Set-rest timer notifications.
- Notification actions (Finish / Abandon buttons inside the notification).
- Wear OS / watchOS.
- Web platform (not used).
