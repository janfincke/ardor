import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

class ProgramRepository {
  final DatabaseHelper _dbHelper;

  ProgramRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Program>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query('programs', orderBy: 'created_at DESC');
    return maps.map((map) => _programFromMap(map)).toList();
  }

  Future<Program?> getById(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'programs',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return _programFromMap(maps.first);
  }

  Future<void> create(Program program) async {
    final db = await _dbHelper.database;
    await db.insert(
      'programs',
      _programToMap(program),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> update(Program program) async {
    final db = await _dbHelper.database;
    await db.update(
      'programs',
      _programToMap(program),
      where: 'id = ?',
      whereArgs: [program.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _dbHelper.database;
    await db.delete('programs', where: 'id = ?', whereArgs: [id]);
  }

  Program _programFromMap(Map<String, dynamic> map) {
    final exercisesJson = jsonDecode(map['exercises_json'] as String) as List;
    return Program(
      id: map['id'] as String,
      name: map['name'] as String,
      exercises: exercisesJson
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, dynamic> _programToMap(Program program) {
    return {
      'id': program.id,
      'name': program.name,
      'exercises_json': jsonEncode(
        program.exercises.map((e) => e.toJson()).toList(),
      ),
      'created_at': program.createdAt.millisecondsSinceEpoch,
    };
  }
}
