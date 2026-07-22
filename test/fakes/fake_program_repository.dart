import 'package:mocktail/mocktail.dart';

import 'package:ardor/database/database_helper.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';

class _UnusedDatabaseHelper extends Mock implements DatabaseHelper {}

/// In-memory ProgramRepository for widget/flow tests. Mirrors the real
/// repository's ordering (created_at DESC) without touching sqlite — ffi
/// database access is unreliable inside flutter_tester on some machines.
class FakeProgramRepository extends ProgramRepository {
  FakeProgramRepository([List<Program>? initial])
    : _programs = [...?initial],
      super(dbHelper: _UnusedDatabaseHelper());

  final List<Program> _programs;

  @override
  Future<List<Program>> getAll() async {
    final sorted = [..._programs]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  @override
  Future<Program?> getById(String id) async {
    for (final program in _programs) {
      if (program.id == id) return program;
    }
    return null;
  }

  @override
  Future<void> create(Program program) async {
    _programs.removeWhere((p) => p.id == program.id);
    _programs.add(program);
  }

  @override
  Future<void> update(Program program) async {
    final index = _programs.indexWhere((p) => p.id == program.id);
    if (index == -1) return;
    _programs[index] = program;
  }

  @override
  Future<void> delete(String id) async {
    _programs.removeWhere((p) => p.id == id);
  }
}
