import 'dart:async';
import 'package:go_router/go_router.dart';
import '../blocs/blocs.dart';
import 'notification_service.dart';
import 'notification_tap.dart';

/// Coordinates between [SessionBloc] state changes and the platform
/// notification service.
///
/// Shows a persistent notification during active sessions and a
/// rest-timer-expired alert. Owns notification-tap navigation.
class NotificationBridge {
  final NotificationService _notificationService;
  final SessionBloc _sessionBloc;
  final GoRouter _router;

  StreamSubscription<SessionState>? _sessionSubscription;
  StreamSubscription<NotificationTap>? _tapSubscription;
  bool _sessionNotificationActive = false;
  bool _wasRestOver = false;

  NotificationBridge({
    required NotificationService notificationService,
    required SessionBloc sessionBloc,
    required GoRouter router,
  }) : _notificationService = notificationService,
       _sessionBloc = sessionBloc,
       _router = router;

  /// Starts listening to [SessionBloc] state and notification taps.
  void init() {
    _sessionSubscription = _sessionBloc.stream.listen(_onSessionState);
    _tapSubscription = _notificationService.taps.listen(_onTap);
  }

  /// Cancels all subscriptions and dismisses active notifications.
  void dispose() {
    _sessionSubscription?.cancel();
    _tapSubscription?.cancel();

    if (_sessionNotificationActive) {
      _sessionNotificationActive = false;
      _notificationService.dismissSessionNotification();
    }
    if (_wasRestOver) {
      _wasRestOver = false;
      _notificationService.dismissRestTimerExpiredNotification();
    }
  }

  void _onSessionState(SessionState state) {
    if (state is SessionActive) {
      if (!_sessionNotificationActive) {
        _sessionNotificationActive = true;
        _notificationService.showSessionNotification();
      }
      final isRestOver = state.isRestOver;
      if (!_wasRestOver && isRestOver) {
        _notificationService.showRestTimerExpiredNotification();
      }
      _wasRestOver = isRestOver;
    } else {
      if (_sessionNotificationActive) {
        _sessionNotificationActive = false;
        _notificationService.dismissSessionNotification();
      }
      if (_wasRestOver) {
        _wasRestOver = false;
        _notificationService.dismissRestTimerExpiredNotification();
      }
    }
  }

  void _onTap(NotificationTap _) {
    try {
      final location =
          _router.routerDelegate.currentConfiguration.last.matchedLocation;
      if (!location.startsWith('/session')) {
        _router.push('/session');
      }
    } catch (_) {
      // If routerDelegate is unavailable (e.g., not yet initialized),
      // navigate directly.
      _router.push('/session');
    }
  }
}
