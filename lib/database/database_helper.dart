import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const defaultDatabaseName = 'ardor.db';
  static const currentDatabaseVersion = 3;

  final String _databaseName;
  final String? _databasePath;
  final DatabaseFactory _databaseFactory;
  Database? _database;

  DatabaseHelper({
    String databaseName = defaultDatabaseName,
    String? databasePath,
    DatabaseFactory? dbFactory,
  }) : _databaseName = databaseName,
       _databasePath = databasePath,
       _databaseFactory = dbFactory ?? databaseFactory;

  static final DatabaseHelper instance = DatabaseHelper();

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = _databasePath ??
        join(await _databaseFactory.getDatabasesPath(), _databaseName);

    return await _databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: currentDatabaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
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
        rest_duration_seconds INTEGER NOT NULL,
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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE set_logs ADD COLUMN actual_rest_seconds INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE sessions ADD COLUMN rest_started_at INTEGER',
      );
      await db.execute(
        'ALTER TABLE sessions ADD COLUMN rest_duration_seconds INTEGER',
      );
    }

    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE exercise_logs ADD COLUMN rest_duration_seconds INTEGER',
      );
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db == null) return;
    await db.close();
    _database = null;
  }
}
