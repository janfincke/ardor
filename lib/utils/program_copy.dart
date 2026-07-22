import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../blocs/blocs.dart';
import '../constants/strings.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';

const _uuid = Uuid();

/// Builds a fully independent deep copy of [source]: new Program id, new
/// creation time, and new ids for every Exercise and ExerciseSet. Exercise
/// order, names, sets (reps/weight), and Rest Timer fields are preserved.
/// Sessions and history are not part of a Program, so nothing else carries over.
Program buildProgramCopy(Program source) {
  return Program(
    id: _uuid.v4(),
    name: '${source.name}${Strings.programCopySuffix}',
    createdAt: DateTime.now(),
    exercises: [
      for (final exercise in source.exercises)
        Exercise(
          id: _uuid.v4(),
          name: exercise.name,
          restDurationSeconds: exercise.restDurationSeconds,
          usesDefaultRestDuration: exercise.usesDefaultRestDuration,
          sets: [
            for (final set in exercise.sets)
              ExerciseSet(id: _uuid.v4(), reps: set.reps, weight: set.weight),
          ],
        ),
    ],
  );
}

/// Copies [source], persists the new Program, refreshes the program list, and
/// opens the existing editor for the copy. The copy is persisted *before*
/// navigation so backing out of the editor still leaves it in the list.
Future<void> handleCopyProgram(
  BuildContext context,
  Program source, {
  ProgramRepository? programRepository,
}) async {
  final copy = buildProgramCopy(source);
  try {
    await (programRepository ?? ProgramRepository()).create(copy);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not copy the program. Please try again.'),
        ),
      );
    }
    return;
  }
  if (!context.mounted) return;
  context.read<ProgramBloc>().add(const LoadPrograms());
  context.push('/program/edit/${copy.id}');
}
