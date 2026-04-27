import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class SessionRepository {
  final DatabaseHelper _dbHelper;

  SessionRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<Session?> getById(String id) async {
    final db = await _dbHelper.database;
    final sessionMaps = await db.query(
      'sessions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (sessionMaps.isEmpty) return null;

    final sessionMap = sessionMaps.first;
    final exerciseLogs = await _getExerciseLogsForSession(db, id);

    return Session(
      id: sessionMap['id'] as String,
      programId: sessionMap['program_id'] as String,
      programName: sessionMap['program_name'] as String,
      startedAt: DateTime.fromMillisecondsSinceEpoch(
        (sessionMap['started_at'] as int?) ?? 0,
      ),
      completedAt: sessionMap['completed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              sessionMap['completed_at'] as int,
            )
          : null,
      exerciseLogs: exerciseLogs,
    );
  }

  Future<List<Session>> getAll() async {
    final db = await _dbHelper.database;
    final sessionMaps = await db.query('sessions', orderBy: 'started_at DESC');
    final sessions = <Session>[];

    for (final sessionMap in sessionMaps) {
      final id = sessionMap['id'] as String;
      final exerciseLogs = await _getExerciseLogsForSession(db, id);
      sessions.add(
        Session(
          id: id,
          programId: sessionMap['program_id'] as String,
          programName: sessionMap['program_name'] as String,
          startedAt: DateTime.fromMillisecondsSinceEpoch(
            (sessionMap['started_at'] as int?) ?? 0,
          ),
          completedAt: sessionMap['completed_at'] != null
              ? DateTime.fromMillisecondsSinceEpoch(
                  sessionMap['completed_at'] as int,
                )
              : null,
          exerciseLogs: exerciseLogs,
        ),
      );
    }

    return sessions;
  }

  Future<List<Session>> getCompleted() async {
    final db = await _dbHelper.database;
    final sessionMaps = await db.query(
      'sessions',
      where: 'completed_at IS NOT NULL',
      orderBy: 'started_at DESC',
    );
    final sessions = <Session>[];

    for (final sessionMap in sessionMaps) {
      final id = sessionMap['id'] as String;
      final exerciseLogs = await _getExerciseLogsForSession(db, id);
      sessions.add(
        Session(
          id: id,
          programId: sessionMap['program_id'] as String,
          programName: sessionMap['program_name'] as String,
          startedAt: DateTime.fromMillisecondsSinceEpoch(
            (sessionMap['started_at'] as int?) ?? 0,
          ),
          completedAt: DateTime.fromMillisecondsSinceEpoch(
            sessionMap['completed_at'] as int,
          ),
          exerciseLogs: exerciseLogs,
        ),
      );
    }

    return sessions;
  }

  Future<Session?> getInProgressSession({Duration? maxAge}) async {
    final db = await _dbHelper.database;

    // Delete stale incomplete sessions older than maxAge
    if (maxAge != null) {
      final staleCutoff = DateTime.now()
          .subtract(maxAge)
          .millisecondsSinceEpoch;
      await db.delete(
        'sessions',
        where: 'completed_at IS NULL AND started_at < ?',
        whereArgs: [staleCutoff],
      );
    }

    String whereClause = 'completed_at IS NULL';
    List<dynamic> whereArgs = [];

    if (maxAge != null) {
      final cutoff = DateTime.now().subtract(maxAge).millisecondsSinceEpoch;
      whereClause += ' AND started_at >= ?';
      whereArgs.add(cutoff);
    }

    final maps = await db.query(
      'sessions',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'started_at DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return getById(maps.first['id'] as String);
  }

  Future<void> create(Session session) async {
    final db = await _dbHelper.database;
    await db.insert('sessions', {
      'id': session.id,
      'program_id': session.programId,
      'program_name': session.programName,
      'started_at': session.startedAt.millisecondsSinceEpoch,
      'completed_at': session.completedAt?.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    for (final exerciseLog in session.exerciseLogs) {
      await _insertExerciseLog(db, session.id, exerciseLog);
    }
  }

  Future<void> update(Session session) async {
    final db = await _dbHelper.database;

    await db.update(
      'sessions',
      {
        'program_name': session.programName,
        'completed_at': session.completedAt?.millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [session.id],
    );

    // Delete existing logs and re-insert
    await db.delete(
      'set_logs',
      where: '''
      exercise_log_id IN (
        SELECT id FROM exercise_logs WHERE session_id = ?
      )
    ''',
      whereArgs: [session.id],
    );
    await db.delete(
      'exercise_logs',
      where: 'session_id = ?',
      whereArgs: [session.id],
    );

    for (final exerciseLog in session.exerciseLogs) {
      await _insertExerciseLog(db, session.id, exerciseLog);
    }
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('sessions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveSetLog(
    String sessionId,
    ExerciseLog exerciseLog,
    SetLog setLog,
  ) async {
    final db = await _dbHelper.database;

    // Ensure exercise_log exists
    final existingLog = await db.query(
      'exercise_logs',
      where: 'id = ?',
      whereArgs: [exerciseLog.id],
      limit: 1,
    );

    if (existingLog.isEmpty) {
      await _insertExerciseLog(db, sessionId, exerciseLog);
    } else {
      // Update target values on existing exercise_log
      final firstSet = exerciseLog.setLogs.isNotEmpty
          ? exerciseLog.setLogs.first
          : null;
      await db.update(
        'exercise_logs',
        {
          'target_sets': exerciseLog.setLogs.length,
          'target_reps': firstSet?.targetReps ?? 0,
          'target_weight': firstSet?.targetWeight ?? 0.0,
        },
        where: 'id = ?',
        whereArgs: [exerciseLog.id],
      );
    }

    // Update or insert set log
    await db.insert('set_logs', {
      'id': setLog.id,
      'exercise_log_id': exerciseLog.id,
      'set_number': setLog.setNumber,
      'target_reps': setLog.targetReps,
      'actual_reps': setLog.actualReps,
      'target_weight': setLog.targetWeight,
      'actual_weight': setLog.actualWeight,
      'completed': setLog.completed ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSetLog(String setLogId) async {
    final db = await _dbHelper.database;
    await db.delete('set_logs', where: 'id = ?', whereArgs: [setLogId]);
  }

  Future<void> completeSession(String sessionId, DateTime completedAt) async {
    final db = await _dbHelper.database;
    await db.update(
      'sessions',
      {'completed_at': completedAt.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<List<ExerciseLog>> _getExerciseLogsForSession(
    Database db,
    String sessionId,
  ) async {
    final exerciseLogMaps = await db.query(
      'exercise_logs',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );

    final exerciseLogs = <ExerciseLog>[];
    for (final map in exerciseLogMaps) {
      final setLogs = await _getSetLogsForExerciseLog(db, map['id'] as String);
      exerciseLogs.add(
        ExerciseLog(
          id: map['id'] as String,
          exerciseId: map['exercise_id'] as String,
          exerciseName: map['exercise_name'] as String,
          setLogs: setLogs,
        ),
      );
    }

    return exerciseLogs;
  }

  Future<List<SetLog>> _getSetLogsForExerciseLog(
    Database db,
    String exerciseLogId,
  ) async {
    final setLogMaps = await db.query(
      'set_logs',
      where: 'exercise_log_id = ?',
      whereArgs: [exerciseLogId],
      orderBy: 'set_number ASC',
    );

    return setLogMaps
        .map(
          (map) => SetLog(
            id: map['id'] as String,
            setNumber: map['set_number'] as int,
            targetReps: map['target_reps'] as int,
            actualReps: map['actual_reps'] as int,
            targetWeight: (map['target_weight'] as num).toDouble(),
            actualWeight: (map['actual_weight'] as num).toDouble(),
            completed: (map['completed'] as int) == 1,
          ),
        )
        .toList();
  }

  Future<void> _insertExerciseLog(
    Database db,
    String sessionId,
    ExerciseLog exerciseLog,
  ) async {
    // Derive target values from setLogs
    final firstSet = exerciseLog.setLogs.isNotEmpty
        ? exerciseLog.setLogs.first
        : null;
    await db.insert('exercise_logs', {
      'id': exerciseLog.id,
      'session_id': sessionId,
      'exercise_id': exerciseLog.exerciseId,
      'exercise_name': exerciseLog.exerciseName,
      'target_sets': exerciseLog.setLogs.length,
      'target_reps': firstSet?.targetReps ?? 0,
      'target_weight': firstSet?.targetWeight ?? 0.0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    for (final setLog in exerciseLog.setLogs) {
      await db.insert('set_logs', {
        'id': setLog.id,
        'exercise_log_id': exerciseLog.id,
        'set_number': setLog.setNumber,
        'target_reps': setLog.targetReps,
        'actual_reps': setLog.actualReps,
        'target_weight': setLog.targetWeight,
        'actual_weight': setLog.actualWeight,
        'completed': setLog.completed ? 1 : 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }
}
