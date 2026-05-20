import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_tap.dart';

const int _kSessionNotificationId = 1;
const int _kRestTimerExpiredNotificationId = 2;
const String _kChannelId = 'active_session';
const String _kRestTimerChannelId = 'rest_timer';
const String _kNavigatePayload = 'navigate:/session';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<NotificationTap> _tapController;

  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    StreamController<NotificationTap>? tapController,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _tapController =
           tapController ?? StreamController<NotificationTap>.broadcast();

  /// Stream of notification-tap events.
  Stream<NotificationTap> get taps => _tapController.stream;

  Future<void> init() async {
    const androidInit = AndroidInitializationSettings('ic_notification');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Create the Android notification channels.
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _kChannelId,
        'Active Session',
        description: 'Shows progress of the current workout session.',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _kRestTimerChannelId,
        'Rest Timer',
        description: 'Alerts when your rest timer has expired.',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  Future<void> showSessionNotification() async {
    try {
      const androidDetails = AndroidNotificationDetails(
        _kChannelId,
        'Active Session',
        channelDescription: 'Shows progress of the current workout session.',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        playSound: false,
        enableVibration: false,
        icon: 'ic_notification',
      );
      const iosDetails = DarwinNotificationDetails(
        presentSound: false,
        presentBadge: false,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _plugin.show(
        _kSessionNotificationId,
        'Workout in progress',
        'Tap to return to the active workout session.',
        details,
        payload: _kNavigatePayload,
      );
    } catch (_) {
      // Silently swallow — notification is best-effort.
    }
  }

  Future<void> dismissSessionNotification() async {
    try {
      await _plugin.cancel(_kSessionNotificationId);
    } catch (_) {
      // Silently swallow.
    }
  }

  /// Shows a one-time notification when the rest timer expires.
  Future<void> showRestTimerExpiredNotification() async {
    try {
      const androidDetails = AndroidNotificationDetails(
        _kRestTimerChannelId,
        'Rest Timer',
        channelDescription: 'Alerts when your rest timer has expired.',
        importance: Importance.high,
        priority: Priority.high,
        ongoing: false,
        autoCancel: true,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        icon: 'ic_notification',
      );
      const iosDetails = DarwinNotificationDetails(
        presentSound: true,
        presentBadge: false,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _plugin.show(
        _kRestTimerExpiredNotificationId,
        'Rest time is over!',
        'Ready for your next set.',
        details,
      );
    } catch (_) {
      // Silently swallow — notification is best-effort.
    }
  }

  /// Dismisses the rest-timer-expired notification.
  Future<void> dismissRestTimerExpiredNotification() async {
    try {
      await _plugin.cancel(_kRestTimerExpiredNotificationId);
    } catch (_) {
      // Silently swallow.
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    if (response.payload != _kNavigatePayload) return;
    if (_tapController.isClosed) return;
    _tapController.add(const NotificationTap());
  }

  void dispose() {
    _tapController.close();
  }
}
