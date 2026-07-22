import 'dart:io';

import 'package:ardor/database/database_helper.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/sqlite_session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late String dbPath;
  late DatabaseHelper dbHelper;
  late SqliteSessionStore sessionStore;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ardor_session_store_test_');
    dbPath = p.join(tempDir.path, 'session_store.db');
    dbHelper = DatabaseHelper(
      databasePath: dbPath,
      dbFactory: databaseFactoryFfi,
    );
    sessionStore = SqliteSessionStore(dbHelper: dbHelper);
  });

  tearDown(() async {
    await dbHelper.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SqliteSessionStore live round-trip', () {
    test(
      'save and load preserve exercise rest timer snapshots for mixed defaults',
      () async {
        final session = Session(
          id: 's1',
          programId: 'p1',
          programName: 'Mixed Rest Day',
          startedAt: DateTime(2024, 1, 15, 10, 0),
          restStartedAt: DateTime(2024, 1, 15, 10, 18),
          restDurationSeconds: 180,
          exerciseLogs: const [
            ExerciseLog(
              id: 'el1',
              exerciseId: 'e1',
              exerciseName: 'Bench Press',
              restDurationSeconds: 45,
              setLogs: [
                SetLog(
                  id: 'sl1',
                  setNumber: 1,
                  targetReps: 10,
                  actualReps: 10,
                  targetWeight: 80,
                  actualWeight: 80,
                  completed: true,
                ),
                SetLog(
                  id: 'sl2',
                  setNumber: 2,
                  targetReps: 10,
                  actualReps: 10,
                  targetWeight: 80,
                  actualWeight: 80,
                  completed: false,
                  actualRestSeconds: 38,
                ),
              ],
            ),
            ExerciseLog(
              id: 'el2',
              exerciseId: 'e2',
              exerciseName: 'Deadlift',
              restDurationSeconds: 180,
              setLogs: [
                SetLog(
                  id: 'sl3',
                  setNumber: 1,
                  targetReps: 5,
                  actualReps: 5,
                  targetWeight: 140,
                  actualWeight: 145,
                  completed: true,
                  actualRestSeconds: 120,
                ),
              ],
            ),
          ],
        );

        await sessionStore.save(session);

        final restored = await sessionStore.load(session.id);

        expect(restored, isNotNull);
        expect(restored!.restStartedAt, session.restStartedAt);
        expect(restored.restDurationSeconds, session.restDurationSeconds);
        expect(_exerciseRestDurationsById(restored), {
          'e1': 45,
          'e2': 180,
        });
        expect(
          restored.exerciseLogs
              .singleWhere((log) => log.exerciseId == 'e1')
              .setLogs[1]
              .actualRestSeconds,
          38,
        );
        expect(
          restored.exerciseLogs
              .singleWhere((log) => log.exerciseId == 'e2')
              .setLogs[0]
              .actualRestSeconds,
          120,
        );
      },
    );

    test('upgrade restores legacy in-progress sessions safely', () async {
      await _seedLegacyVersion2Database(dbPath);

      final restored = await sessionStore.getInProgress();

      expect(restored, isNotNull);
      expect(restored!.id, 'legacy-session');
      expect(restored.restStartedAt, DateTime(2024, 1, 15, 9, 35));
      expect(restored.restDurationSeconds, 75);
      expect(_exerciseRestDurationsById(restored), {
        'e1': 75,
        'e2': 75,
      });
      expect(
        restored.exerciseLogs
            .singleWhere((log) => log.exerciseId == 'e2')
            .setLogs
            .single
            .actualRestSeconds,
        60,
      );
    });
  });
}

Map<String, int> _exerciseRestDurationsById(Session session) {
  return {
    for (final log in session.exerciseLogs) log.exerciseId: log.restDurationSeconds,
  };
}

Future<void> _seedLegacyVersion2Database(String dbPath) async {
  final legacyDb = await databaseFactoryFfi.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createVersion2Schema(db);
      },
    ),
  );

  await legacyDb.insert('sessions', {
    'id': 'legacy-session',
    'program_id': 'p1',
    'program_name': 'Legacy Mixed Rest Day',
    'started_at': DateTime(2024, 1, 15, 9, 0).millisecondsSinceEpoch,
    'completed_at': null,
    'rest_started_at': DateTime(2024, 1, 15, 9, 35).millisecondsSinceEpoch,
    'rest_duration_seconds': 75,
  });

  await legacyDb.insert('exercise_logs', {
    'id': 'legacy-el1',
    'session_id': 'legacy-session',
    'exercise_id': 'e1',
    'exercise_name': 'Incline Bench',
    'target_sets': 2,
    'target_reps': 8,
    'target_weight': 70.0,
  });
  await legacyDb.insert('exercise_logs', {
    'id': 'legacy-el2',
    'session_id': 'legacy-session',
    'exercise_id': 'e2',
    'exercise_name': 'Rows',
    'target_sets': 1,
    'target_reps': 12,
    'target_weight': 50.0,
  });

  await legacyDb.insert('set_logs', {
    'id': 'legacy-sl1',
    'exercise_log_id': 'legacy-el1',
    'set_number': 1,
    'target_reps': 8,
    'actual_reps': 8,
    'target_weight': 70.0,
    'actual_weight': 70.0,
    'completed': 1,
    'actual_rest_seconds': 0,
  });
  await legacyDb.insert('set_logs', {
    'id': 'legacy-sl2',
    'exercise_log_id': 'legacy-el2',
    'set_number': 1,
    'target_reps': 12,
    'actual_reps': 12,
    'target_weight': 50.0,
    'actual_weight': 52.5,
    'completed': 1,
    'actual_rest_seconds': 60,
  });

  await legacyDb.close();
}

Future<void> _createVersion2Schema(Database db) async {
  await db.execute('''
    CREATE TABLE programs (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      exercises_json TEXT NOT NULL,
      created_at INTEGER NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE sessions (
      id TEXT PRIMARY KEY,
      program_id TEXT NOT NULL,
      program_name TEXT NOT NULL,
      started_at INTEGER NOT NULL,
      completed_at INTEGER,
      rest_started_at INTEGER,
      rest_duration_seconds INTEGER
    )
  ''');

  await db.execute('''
    CREATE TABLE exercise_logs (
      id TEXT PRIMARY KEY,
      session_id TEXT NOT NULL,
      exercise_id TEXT NOT NULL,
      exercise_name TEXT NOT NULL,
      target_sets INTEGER NOT NULL,
      target_reps INTEGER NOT NULL,
      target_weight REAL NOT NULL,
      FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
    )
  ''');

  await db.execute('''
    CREATE TABLE set_logs (
      id TEXT PRIMARY KEY,
      exercise_log_id TEXT NOT NULL,
      set_number INTEGER NOT NULL,
      target_reps INTEGER NOT NULL,
      actual_reps INTEGER NOT NULL,
      target_weight REAL NOT NULL,
      actual_weight REAL NOT NULL,
      completed INTEGER NOT NULL,
      actual_rest_seconds INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (exercise_log_id) REFERENCES exercise_logs(id) ON DELETE CASCADE
    )
  ''');
}
