import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import '../router.dart';

const int _kSessionNotificationId = 1;
const String _kChannelId = 'active_session';
const String _kNavigatePayload = 'navigate:/session';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin;

  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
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

  Future<void> showSessionNotification({
    required String programName,
    required String elapsed,
  }) async {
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
        programName,
        'Active • $elapsed',
        details,
        payload: _kNavigatePayload,
      );
    } catch (_) {
      // Silently swallow — notification is best-effort.
    }
  }

  Future<void> updateSessionNotification({
    required String programName,
    required String elapsed,
  }) => showSessionNotification(programName: programName, elapsed: elapsed);

  Future<void> dismissSessionNotification() async {
    try {
      await _plugin.cancel(_kSessionNotificationId);
    } catch (_) {
      // Silently swallow.
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    if (response.payload != _kNavigatePayload) return;
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    GoRouter.of(context).push('/session');
  }
}
