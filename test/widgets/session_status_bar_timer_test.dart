import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/main.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';
import 'package:ardor/services/services.dart';
import 'package:ardor/widgets/widgets.dart';

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

class MockNotificationService extends Mock implements NotificationService {}

class MockSessionStore extends Mock implements SessionStore {}

class MockSessionOverlayBloc
    extends MockBloc<SessionOverlayEvent, SessionOverlayState>
    implements SessionOverlayBloc {}

Session _makeSession() => Session(
  id: 'sid',
  programId: 'pid',
  programName: 'Push Day',
  startedAt: DateTime(2024, 1, 1),
  exerciseLogs: const [],
);

SessionActive _active(int elapsedSeconds) =>
    SessionActive(session: _makeSession(), elapsedSeconds: elapsedSeconds);

MockNotificationService _mockNotif() {
  final n = MockNotificationService();
  when(() => n.showSessionNotification()).thenAnswer((_) async {});
  when(() => n.dismissSessionNotification()).thenAnswer((_) async {});
  when(() => n.showRestTimerExpiredNotification()).thenAnswer((_) async {});
  when(() => n.dismissRestTimerExpiredNotification()).thenAnswer((_) async {});
  when(() => n.taps).thenAnswer((_) => const Stream.empty());
  when(() => n.dispose()).thenReturn(null);
  return n;
}

MockSessionOverlayBloc _mockOverlayBloc() {
  final bloc = MockSessionOverlayBloc();
  when(() => bloc.state).thenReturn(const OverlayHidden());
  return bloc;
}

void main() {
  late MockSessionBloc sessionBloc;
  late MockSessionOverlayBloc overlayBloc;

  setUp(() {
    sessionBloc = MockSessionBloc();
    overlayBloc = _mockOverlayBloc();
  });

  testWidgets('overlay bar shows initial elapsed time', (tester) async {
    whenListen<SessionState>(
      sessionBloc,
      const Stream.empty(),
      initialState: _active(0),
    );
    // Make the overlay bloc emit OverlayVisible so the bar shows
    whenListen<SessionOverlayState>(
      overlayBloc,
      const Stream.empty(),
      initialState: OverlayVisible(_active(0)),
    );

    await tester.pumpWidget(
      GymTrackerApp(
        sessionBloc: sessionBloc,
        sessionOverlayBloc: overlayBloc,
        notificationService: _mockNotif(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('00:00'), findsOneWidget);
  });

  testWidgets('overlay bar updates when SessionBloc emits new elapsedSeconds', (
    tester,
  ) async {
    final controller = StreamController<SessionOverlayState>();

    whenListen<SessionState>(
      sessionBloc,
      const Stream.empty(),
      initialState: _active(0),
    );
    whenListen<SessionOverlayState>(
      overlayBloc,
      controller.stream,
      initialState: OverlayVisible(_active(0)),
    );

    await tester.pumpWidget(
      GymTrackerApp(
        sessionBloc: sessionBloc,
        sessionOverlayBloc: overlayBloc,
        notificationService: _mockNotif(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('00:00'), findsOneWidget);

    // Emit a tick at 65 seconds; drain microtasks then render
    controller.add(OverlayVisible(_active(65)));
    await tester.pump(Duration.zero);
    await tester.pump();

    // Overlay must now display 01:05
    expect(find.text('01:05'), findsOneWidget);
    expect(find.text('00:00'), findsNothing);

    await controller.close();
  });

  testWidgets('overlay Abandon button does not open duplicate dialogs', (
    tester,
  ) async {
    whenListen<SessionState>(
      sessionBloc,
      const Stream.empty(),
      initialState: _active(0),
    );
    whenListen<SessionOverlayState>(
      overlayBloc,
      const Stream.empty(),
      initialState: OverlayVisible(_active(0)),
    );

    await tester.pumpWidget(
      GymTrackerApp(
        sessionBloc: sessionBloc,
        sessionOverlayBloc: overlayBloc,
        notificationService: _mockNotif(),
      ),
    );
    await tester.pumpAndSettle();

    final overlayAbandon = find.descendant(
      of: find.byType(SessionStatusBar),
      matching: find.text('Abandon'),
    );

    // Tap Abandon to open the dialog
    await tester.tap(overlayAbandon);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);

    // Tap Abandon again while dialog is still open
    await tester.tap(overlayAbandon);
    await tester.pumpAndSettle();

    // Should still be only one dialog
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
