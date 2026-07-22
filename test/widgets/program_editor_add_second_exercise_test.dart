import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ardor/screens/program_editor_screen.dart';

Future<void> addExerciseNamed(WidgetTester tester, String name) async {
  final sheet = find.byType(BottomSheet);
  final nameField = find
      .descendant(of: sheet, matching: find.byType(TextFormField))
      .first;
  final sheetSubmit = find.descendant(
    of: sheet,
    matching: find.widgetWithText(ElevatedButton, 'Add Exercise'),
  );
  await tester.enterText(nameField, name);
  await tester.ensureVisible(sheetSubmit);
  await tester.tap(sheetSubmit);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'after adding the first exercise, Add Exercise remains visible on a phone',
    (tester) async {
      // Phone-width surface — matches where users report the button missing.
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: ProgramEditorScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Exercise'));
      await tester.pumpAndSettle();
      await addExerciseNamed(tester, 'Bench Press');

      expect(find.text('Exercises (1)'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);

      final addExercise = find.widgetWithText(TextButton, 'Add Exercise');
      expect(
        addExercise,
        findsOneWidget,
        reason: 'Add Exercise control must exist after the first exercise.',
      );
      expect(
        addExercise.hitTestable(),
        findsOneWidget,
        reason:
            'Add Exercise must be visible and tappable on a phone-sized '
            'screen after the first exercise — being in the tree is not enough.',
      );

      await tester.tap(addExercise.hitTestable());
      await tester.pumpAndSettle();
      await addExerciseNamed(tester, 'Squat');

      expect(find.text('Exercises (2)'), findsOneWidget);
      expect(find.text('Bench Press'), findsOneWidget);
      expect(find.text('Squat'), findsOneWidget);
    },
  );
}
