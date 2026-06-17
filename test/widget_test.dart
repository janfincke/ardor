import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/main.dart';
import 'package:ardor/services/services.dart';

class MockNotificationService extends Mock implements NotificationService {}

class MockProgramBloc extends MockBloc<ProgramEvent, ProgramState>
    implements ProgramBloc {}

class MockSessionOverlayBloc
    extends MockBloc<SessionOverlayEvent, SessionOverlayState>
    implements SessionOverlayBloc {}

MockProgramBloc mockProgramBloc() {
  final bloc = MockProgramBloc();
  whenListen<ProgramState>(
    bloc,
    const Stream.empty(),
    initialState: const ProgramLoaded([]),
  );
  return bloc;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    final notificationService = MockNotificationService();
    when(() => notificationService.init()).thenAnswer((_) async {});
    when(
      () => notificationService.showSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.dismissSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.showRestTimerExpiredNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.dismissRestTimerExpiredNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.taps,
    ).thenAnswer((_) => const Stream.empty());
    when(() => notificationService.dispose()).thenReturn(null);

    final overlayBloc = MockSessionOverlayBloc();
    when(() => overlayBloc.state).thenReturn(const OverlayHidden());
    when(
      () => overlayBloc.stream,
    ).thenAnswer((_) => Stream.fromIterable([const OverlayHidden()]));
    when(() => overlayBloc.close()).thenAnswer((_) async {});

    await tester.pumpWidget(
      GymTrackerApp(
        notificationService: notificationService,
        sessionOverlayBloc: overlayBloc,
        programBloc: mockProgramBloc(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify app launches with correct title
    expect(find.text('Ardor'), findsOneWidget);
  });
}
