import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';
import 'package:ardor/database/database_helper.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';

class MockDatabaseHelper extends Mock implements DatabaseHelper {}

class MockDatabase extends Mock implements Database {}

void main() {
  late MockDatabase mockDatabase;
  late ProgramRepository programRepository;
  late SessionRepository sessionRepository;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    mockDatabase = MockDatabase();
    final mockHelper = MockDatabaseHelper();
    when(() => mockHelper.database).thenAnswer((_) async => mockDatabase);

    programRepository = ProgramRepository(dbHelper: mockHelper);
    sessionRepository = SessionRepository(dbHelper: mockHelper);
  });

  group('ProgramRepository', () {
    final testProgram = Program(
      id: 'p1',
      name: 'Push Day',
      exercises: const [
        Exercise(
          id: 'e1',
          name: 'Bench Press',
          sets: [
            ExerciseSet(id: 'set1', reps: 10, weight: 80.0),
            ExerciseSet(id: 'set2', reps: 10, weight: 80.0),
            ExerciseSet(id: 'set3', reps: 10, weight: 80.0),
          ],
        ),
      ],
      createdAt: DateTime(2024, 1, 15),
    );

    test('create inserts program correctly', () async {
      when(
        () => mockDatabase.insert(
          any(),
          any(),
          conflictAlgorithm: any(named: 'conflictAlgorithm'),
        ),
      ).thenAnswer((_) async => 1);

      await programRepository.create(testProgram);

      verify(
        () => mockDatabase.insert(
          'programs',
          any(
            that: isA<Map<String, dynamic>>().having(
              (m) => m['id'],
              'id',
              'p1',
            ),
          ),
          conflictAlgorithm: ConflictAlgorithm.replace,
        ),
      ).called(1);
    });

    test('getAll returns list of programs', () async {
      const json =
          '[{"id":"e1","name":"Bench","sets":[{"id":"set1","reps":10,"weight":80.0}]}]';
      when(
        () => mockDatabase.query(any(), orderBy: any(named: 'orderBy')),
      ).thenAnswer(
        (_) async => [
          {
            'id': 'p1',
            'name': 'Push Day',
            'exercises_json': json,
            'created_at': DateTime(2024, 1, 15).millisecondsSinceEpoch,
          },
        ],
      );

      final programs = await programRepository.getAll();

      expect(programs.length, 1);
      expect(programs.first.id, 'p1');
      expect(programs.first.name, 'Push Day');
      expect(programs.first.exercises.length, 1);
    });

    test('getById returns null when not found', () async {
      when(
        () => mockDatabase.query(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => []);

      final program = await programRepository.getById('nonexistent');

      expect(program, null);
    });

    test('delete removes program', () async {
      when(
        () => mockDatabase.delete(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 1);

      await programRepository.delete('p1');

      verify(
        () =>
            mockDatabase.delete('programs', where: 'id = ?', whereArgs: ['p1']),
      ).called(1);
    });
  });

  group('SessionRepository', () {
    final testSession = Session(
      id: 's1',
      programId: 'p1',
      programName: 'Push Day',
      startedAt: DateTime(2024, 1, 15, 10, 0),
      exerciseLogs: const [],
    );

    test('create inserts session correctly', () async {
      when(
        () => mockDatabase.insert(
          any(),
          any(),
          conflictAlgorithm: any(named: 'conflictAlgorithm'),
        ),
      ).thenAnswer((_) async => 1);

      await sessionRepository.create(testSession);

      verify(
        () => mockDatabase.insert(
          'sessions',
          any(
            that: isA<Map<String, dynamic>>().having(
              (m) => m['id'],
              'id',
              's1',
            ),
          ),
          conflictAlgorithm: ConflictAlgorithm.replace,
        ),
      ).called(1);
    });

    test('completeSession updates completedAt', () async {
      when(
        () => mockDatabase.update(
          any(),
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 1);

      final completedAt = DateTime(2024, 1, 15, 11, 0);
      await sessionRepository.completeSession('s1', completedAt);

      verify(
        () => mockDatabase.update(
          'sessions',
          {'completed_at': completedAt.millisecondsSinceEpoch},
          where: 'id = ?',
          whereArgs: ['s1'],
        ),
      ).called(1);
    });

    test('deleteSetLog executes correct SQL', () async {
      when(
        () => mockDatabase.delete(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 1);

      await sessionRepository.deleteSetLog('sl1');

      verify(
        () => mockDatabase.delete(
          'set_logs',
          where: 'id = ?',
          whereArgs: ['sl1'],
        ),
      ).called(1);
    });

    test('saveSetLog updates exercise_log targets when row exists', () async {
      when(
        () => mockDatabase.query(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer(
        (_) async => [
          {'id': 'el1'},
        ],
      );

      when(
        () => mockDatabase.update(
          any(),
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 1);

      when(
        () => mockDatabase.insert(
          any(),
          any(),
          conflictAlgorithm: any(named: 'conflictAlgorithm'),
        ),
      ).thenAnswer((_) async => 1);

      final exerciseLog = ExerciseLog(
        id: 'el1',
        exerciseId: 'e1',
        exerciseName: 'Bench Press',
        setLogs: [
          SetLog(
            id: 'sl1',
            setNumber: 1,
            targetReps: 12,
            actualReps: 12,
            targetWeight: 85.0,
            actualWeight: 85.0,
            completed: true,
          ),
          SetLog(
            id: 'sl2',
            setNumber: 2,
            targetReps: 12,
            actualReps: 10,
            targetWeight: 85.0,
            actualWeight: 85.0,
            completed: false,
          ),
        ],
      );

      await sessionRepository.saveSetLog(
        's1',
        exerciseLog,
        exerciseLog.setLogs.first,
      );

      verify(
        () => mockDatabase.update(
          'exercise_logs',
          {'target_sets': 2, 'target_reps': 12, 'target_weight': 85.0},
          where: 'id = ?',
          whereArgs: ['el1'],
        ),
      ).called(1);
    });

    test('getInProgressSession deletes stale with maxAge threshold', () async {
      when(
        () => mockDatabase.delete(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 0);

      when(
        () => mockDatabase.query(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
          orderBy: any(named: 'orderBy'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => []);

      await sessionRepository.getInProgressSession(
        maxAge: const Duration(hours: 24),
      );

      verify(
        () => mockDatabase.delete(
          'sessions',
          where: 'completed_at IS NULL AND started_at < ?',
          whereArgs: any(named: 'whereArgs'),
        ),
      ).called(1);
    });

    test('getInProgressSession orders by started_at DESC', () async {
      when(
        () => mockDatabase.delete(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 0);

      when(
        () => mockDatabase.query(
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
          orderBy: any(named: 'orderBy'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => []);

      await sessionRepository.getInProgressSession(
        maxAge: const Duration(hours: 24),
      );

      verify(
        () => mockDatabase.query(
          'sessions',
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
          orderBy: 'started_at DESC',
          limit: 1,
        ),
      ).called(1);
    });

    test('getAll returns empty list when no sessions', () async {
      when(
        () => mockDatabase.query(any(), orderBy: any(named: 'orderBy')),
      ).thenAnswer((_) async => []);

      final sessions = await sessionRepository.getAll();

      expect(sessions, isEmpty);
    });
  });
}
