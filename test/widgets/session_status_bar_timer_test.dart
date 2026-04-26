import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/main.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/services/services.dart';

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

class MockNotificationService extends Mock implements NotificationService {}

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
  when(
    () => n.showSessionNotification(
      programName: any(named: 'programName'),
      elapsed: any(named: 'elapsed'),
    ),
  ).thenAnswer((_) async {});
  when(
    () => n.updateSessionNotification(
      programName: any(named: 'programName'),
      elapsed: any(named: 'elapsed'),
    ),
  ).thenAnswer((_) async {});
  when(() => n.dismissSessionNotification()).thenAnswer((_) async {});
  return n;
}

void main() {
  late MockSessionBloc sessionBloc;

  setUp(() {
    sessionBloc = MockSessionBloc();
  });

  testWidgets('overlay bar shows initial elapsed time', (tester) async {
    whenListen<SessionState>(
      sessionBloc,
      const Stream.empty(),
      initialState: _active(0),
    );

    await tester.pumpWidget(
      GymTrackerApp(
        sessionBloc: sessionBloc,
        notificationService: _mockNotif(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('00:00'), findsOneWidget);
  });

  testWidgets('overlay bar updates when SessionBloc emits new elapsedSeconds', (
    tester,
  ) async {
    final controller = StreamController<SessionState>();

    whenListen<SessionState>(
      sessionBloc,
      controller.stream,
      initialState: _active(0),
    );

    await tester.pumpWidget(
      GymTrackerApp(
        sessionBloc: sessionBloc,
        notificationService: _mockNotif(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('00:00'), findsOneWidget);

    // Emit a tick at 65 seconds; drain microtasks then render
    controller.add(_active(65));
    await tester.pump(Duration.zero);
    await tester.pump();

    // Overlay must now display 01:05
    expect(find.text('01:05'), findsOneWidget);
    expect(find.text('00:00'), findsNothing);

    await controller.close();
  });
}
