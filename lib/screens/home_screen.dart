import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../constants/strings.dart';
import '../blocs/blocs.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../theme.dart';
import '../utils/program_copy.dart';
import '../utils/session_utils.dart';

class HomeScreen extends StatelessWidget {
  final ProgramRepository? programRepository;

  const HomeScreen({super.key, this.programRepository});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          Strings.appName,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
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
                    Icon(
                      Icons.fitness_center,
                      size: 64,
                      color: AppTheme.brandPrimary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      Strings.noProgramsTitle,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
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

            return BlocBuilder<SessionBloc, SessionState>(
              builder: (context, sessionState) {
                final hasActiveSession = sessionState is SessionActive;
                return ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.contentHorizontalPadding,
                    vertical: 16,
                  ),
                  children: [
                    for (final program in state.programs)
                      _ProgramListTile(
                        program: program,
                        hasActiveSession: hasActiveSession,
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
                            handleStartSession(context, program.id);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Add exercises first'),
                              ),
                            );
                          }
                        },
                        onEdit: () =>
                            context.push('/program/edit/${program.id}'),
                        onCopy: () => handleCopyProgram(
                          context,
                          program,
                          programRepository: programRepository,
                        ),
                      ),
                  ],
                );
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: BlocBuilder<ProgramBloc, ProgramState>(
        builder: (context, state) {
          // Empty state already has a Create Program CTA; once programs exist,
          // keep creation available via FAB.
          if (state is ProgramLoaded && state.programs.isNotEmpty) {
            return FloatingActionButton(
              onPressed: () => context.push('/program/new'),
              tooltip: 'Create Program',
              child: const Icon(Icons.add),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _ProgramListTile extends StatelessWidget {
  final Program program;
  final bool hasActiveSession;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onStart;
  final VoidCallback onEdit;
  final VoidCallback onCopy;

  const _ProgramListTile({
    required this.program,
    required this.hasActiveSession,
    required this.onTap,
    required this.onDelete,
    required this.onStart,
    required this.onEdit,
    required this.onCopy,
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
        color: AppTheme.error,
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
          title: Text(
            program.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${program.exercises.length} exercises · ${program.totalSets} sets',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onStart,
                iconSize: 32,
                icon: Icon(
                  Icons.play_arrow,
                  color: hasExercises
                      ? AppTheme.success
                      : Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.38),
                ),
                tooltip: hasExercises ? 'Start Session' : 'Add exercises first',
              ),
              GestureDetector(
                onTap: hasActiveSession ? () {} : null,
                child: IconButton(
                  onPressed: hasActiveSession ? null : onEdit,
                  iconSize: 28,
                  icon: Icon(
                    Icons.edit,
                    color: hasActiveSession
                        ? Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.38)
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  tooltip: hasActiveSession
                      ? 'Finish active session to edit'
                      : 'Edit Program',
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                tooltip: 'Program options',
                onSelected: (value) {
                  if (value == 'copy') onCopy();
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'copy',
                    child: Row(
                      children: [
                        Icon(Icons.copy, size: 20),
                        SizedBox(width: 12),
                        Text('Copy'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
