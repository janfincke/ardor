import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../blocs/blocs.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../theme.dart';
import '../utils/program_copy.dart';
import '../utils/session_utils.dart';

class ProgramDetailScreen extends StatefulWidget {
  final String programId;
  final ProgramRepository? programRepository;

  const ProgramDetailScreen({
    super.key,
    required this.programId,
    this.programRepository,
  });

  @override
  State<ProgramDetailScreen> createState() => _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends State<ProgramDetailScreen>
    with WidgetsBindingObserver {
  late final _programRepository =
      widget.programRepository ?? ProgramRepository();
  Program? _program;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadProgram();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadProgram();
    }
  }

  Future<void> _loadProgram() async {
    final program = await _programRepository.getById(widget.programId);
    if (mounted) {
      setState(() {
        _program = program;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _program == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Program')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final program = _program!;
    final exercisesEmpty = program.exercises.isEmpty;

    return BlocBuilder<SessionBloc, SessionState>(
      builder: (context, sessionState) {
        final hasActiveSession = sessionState is SessionActive;
        return Scaffold(
          appBar: AppBar(
            title: Text(program.name),
            actions: [
              IconButton(
                icon: Icon(
                  Icons.edit,
                  color: hasActiveSession
                      ? Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.38)
                      : null,
                ),
                onPressed: hasActiveSession
                    ? null
                    : () async {
                        await context.push('/program/edit/${widget.programId}');
                        _loadProgram();
                      },
                tooltip: hasActiveSession
                    ? 'Finish active session to edit'
                    : 'Edit Program',
              ),
              IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () => handleCopyProgram(
                  context,
                  program,
                  programRepository: _programRepository,
                ),
                tooltip: 'Copy Program',
              ),
              FilledButton(
                onPressed: exercisesEmpty
                    ? null
                    : () => handleStartSession(context, widget.programId),
                child: const Text('Start'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: exercisesEmpty
              ? Center(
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
                        'No exercises yet',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.contentHorizontalPadding,
                    vertical: 16,
                  ),
                  children: [
                    const SizedBox(height: 16),
                    for (final exercise in program.exercises)
                      _ExerciseListTile(exercise: exercise),
                  ],
                ),
        );
      },
    );
  }
}

class _ExerciseListTile extends StatelessWidget {
  final Exercise exercise;

  const _ExerciseListTile({required this.exercise});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(exercise.name),
      trailing: Text(
        '${exercise.sets.length} sets',
        style: TextStyle(color: Colors.grey[600], fontSize: 16),
      ),
    );
  }
}
