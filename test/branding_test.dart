import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ardor/blocs/blocs.dart';
import 'package:ardor/main.dart';
import 'package:ardor/services/services.dart';

class MockNotificationService extends Mock implements NotificationService {}

class MockProgramBloc extends MockBloc<ProgramEvent, ProgramState>
    implements ProgramBloc {}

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

  testWidgets('MaterialApp.title is Ardor', (tester) async {
    final notificationService = MockNotificationService();
    when(() => notificationService.init()).thenAnswer((_) async {});
    when(
      () => notificationService.showSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.dismissSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.taps,
    ).thenAnswer((_) => const Stream.empty());
    when(() => notificationService.dispose()).thenReturn(null);

    await tester.pumpWidget(
      GymTrackerApp(
        notificationService: notificationService,
        programBloc: mockProgramBloc(),
      ),
    );
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.title, 'Ardor');
  });

  testWidgets('Home app bar displays Ardor', (tester) async {
    final notificationService = MockNotificationService();
    when(() => notificationService.init()).thenAnswer((_) async {});
    when(
      () => notificationService.showSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.dismissSessionNotification(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.taps,
    ).thenAnswer((_) => const Stream.empty());
    when(() => notificationService.dispose()).thenReturn(null);

    await tester.pumpWidget(
      GymTrackerApp(
        notificationService: notificationService,
        programBloc: mockProgramBloc(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ardor'), findsOneWidget);
  });
}
