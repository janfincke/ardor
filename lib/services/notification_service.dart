import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_tap.dart';

const int _kSessionNotificationId = 1;
const String _kChannelId = 'active_session';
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

    // Create the Android notification channel.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _kChannelId,
            'Active Session',
            description: 'Shows progress of the current workout session.',
            importance: Importance.low,
            playSound: false,
            enableVibration: false,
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

  void _onNotificationTap(NotificationResponse response) {
    if (response.payload != _kNavigatePayload) return;
    if (_tapController.isClosed) return;
    _tapController.add(const NotificationTap());
  }

  void dispose() {
    _tapController.close();
  }
}
