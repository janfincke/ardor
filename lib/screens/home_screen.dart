import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../blocs/blocs.dart';
import '../models/models.dart';
import '../theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gym Tracker'),
        actions: [
          BlocBuilder<ProgramBloc, ProgramState>(
            builder: (context, state) {
              if (state is ProgramLoaded && state.programs.isNotEmpty) {
                return IconButton(
                  onPressed: () => context.push('/history'),
                  icon: const Icon(Icons.history),
                  tooltip: 'Workout History',
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocBuilder<ProgramBloc, ProgramState>(
        builder: (context, state) {
          if (state is ProgramLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ProgramError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<ProgramBloc>().add(const LoadPrograms());
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is ProgramLoaded) {
            if (state.programs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.fitness_center,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No programs yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/program/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Program'),
                    ),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.contentHorizontalPadding,
                vertical: 16,
              ),
              children: [
                for (final program in state.programs)
                  _ProgramListTile(
                    program: program,
                    onTap: () => context.push('/program/${program.id}'),
                    onDelete: () {
                      context.read<ProgramBloc>().add(
                        DeleteProgram(program.id),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${program.name} deleted'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () {
                              context.read<ProgramBloc>().add(
                                AddProgram(program),
                              );
                            },
                          ),
                        ),
                      );
                    },
                    onStart: () {
                      if (program.exercises.isNotEmpty) {
                        context.push('/session/${program.id}');
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Add exercises first')),
                        );
                      }
                    },
                    onEdit: () => context.push('/program/edit/${program.id}'),
                    onRename: () => _showRenameDialog(context, program),
                  ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Future<void> _showRenameDialog(BuildContext context, Program program) async {
    final controller = TextEditingController(text: program.name);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Program'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Program Name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Rename'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && result != program.name) {
      context.read<ProgramBloc>().add(
        RenameProgram(programId: program.id, newName: result),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Renamed to "$result"')));
    }
  }
}

class _ProgramListTile extends StatelessWidget {
  final Program program;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onStart;
  final VoidCallback onEdit;
  final VoidCallback onRename;

  const _ProgramListTile({
    required this.program,
    required this.onTap,
    required this.onDelete,
    required this.onStart,
    required this.onEdit,
    required this.onRename,
  });

  @override
  Widget build(BuildContext context) {
    final hasExercises = program.exercises.isNotEmpty;

    return Dismissible(
      key: Key(program.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.only(
            left: 16,
            top: 12,
            bottom: 12,
            right: 8,
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  program.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              IconButton(
                onPressed: onRename,
                icon: const Icon(Icons.edit, size: 18, color: Colors.grey),
                tooltip: 'Rename Program',
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${program.exercises.length} exercises · ${program.totalSets} sets',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onStart,
                icon: Icon(
                  Icons.play_arrow,
                  color: hasExercises ? Colors.green : Colors.grey,
                ),
                tooltip: hasExercises ? 'Start Session' : 'Add exercises first',
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.settings, color: Colors.grey),
                tooltip: 'Edit Program',
              ),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
