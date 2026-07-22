import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../blocs/blocs.dart';
import '../constants/strings.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../theme.dart';
import '../utils/session_utils.dart';
import '../widgets/widgets.dart';

class ActiveSessionScreen extends StatefulWidget {
  final String? programId;
  final String? sessionId;

  const ActiveSessionScreen({super.key, this.programId, this.sessionId});

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  final _programRepository = ProgramRepository();
  bool _sessionStarted = false;
  bool _finishDialogOpen = false;
  bool _abandonDialogOpen = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && !_sessionStarted) {
        _sessionStarted = true;
        _startSession();
      }
    });
  }

  @override
  void dispose() {
    _sessionStarted = false;
    super.dispose();
  }

  Future<void> _showFinishDialog(SessionActive state) async {
    if (_finishDialogOpen) return;
    _finishDialogOpen = true;
    try {
      final bloc = context.read<SessionBloc>();
      if (!hasUnfinishedSets(state)) {
        if (mounted) bloc.add(const FinishSession());
        final finalState = await bloc.stream.firstWhere(
          (s) =>
              s is SessionCompleted || s is SessionInitial || s is SessionError,
        );
        if (finalState is SessionCompleted && mounted) {
          context.go('/session/summary/${finalState.session.id}');
        }
        return;
      }

      final count = unfinishedSetCount(state);
      final result = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(Strings.finishSessionTitle),
          content: Text(
            'You have $count unfinished set${count == 1 ? '' : 's'}. Finish anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Finish'),
            ),
          ],
        ),
      );

      if (result == true && mounted) {
        bloc.add(const FinishSession());
        final finalState = await bloc.stream.firstWhere(
          (s) =>
              s is SessionCompleted || s is SessionInitial || s is SessionError,
        );
        if (finalState is SessionCompleted && mounted) {
          context.go('/session/summary/${finalState.session.id}');
        }
      }
    } finally {
      _finishDialogOpen = false;
    }
  }

  Future<void> _showAbandonDialog() async {
    if (_abandonDialogOpen) return;
    _abandonDialogOpen = true;
    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(Strings.abandonSessionTitle),
          content: const Text(Strings.abandonSessionBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Abandon'),
            ),
          ],
        ),
      );

      if (result == true && mounted) {
        context.read<SessionBloc>().add(const AbortSession());
        context.pop();
      }
    } finally {
      _abandonDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionBloc, SessionState>(
      builder: (context, state) {
        if (state is SessionLoading) {
          return Scaffold(
            appBar: AppBar(title: const Text('Starting Session...')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (state is SessionError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Error')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.pop(),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is SessionActive) {
          return _buildActiveSession(context, state);
        }

        if (state is SessionCompleted) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Loading...')),
          body: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }

  Future<void> _startSession() async {
    final bloc = context.read<SessionBloc>();
    if (bloc.state is SessionActive || bloc.state is SessionLoading) {
      return;
    }
    if (widget.sessionId != null) {
      bloc.add(LoadSession(widget.sessionId!));
    } else if (widget.programId != null) {
      final program = await _programRepository.getById(widget.programId!);
      if (program != null && mounted) {
        bloc.add(StartSession(program));
      }
    }
  }

  Widget _buildActiveSession(BuildContext context, SessionActive state) {
    return Scaffold(
      appBar: AppBar(
        title: Text(state.session.programName),
        actions: [_buildRestTimerAppBarAction(state)],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              state.formattedTime,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(
                left: AppTheme.contentHorizontalPadding,
                right: AppTheme.contentHorizontalPadding,
                top: 16,
                bottom: AppTheme.bottomSafePadding + 60,
              ),
              itemCount: state.session.exerciseLogs.length,
              itemBuilder: (context, index) {
                final exerciseLog = state.session.exerciseLogs[index];
                return _ExerciseCard(
                  exerciseLog: exerciseLog,
                  onSetComplete: (setNumber, reps, weight) {
                    context.read<SessionBloc>().add(
                      CompleteSet(
                        exerciseLogId: exerciseLog.id,
                        setNumber: setNumber,
                        actualReps: reps,
                        actualWeight: weight,
                      ),
                    );
                  },
                  onUndoComplete: (setNumber) {
                    context.read<SessionBloc>().add(
                      UndoCompleteSet(
                        exerciseLogId: exerciseLog.id,
                        setNumber: setNumber,
                      ),
                    );
                  },
                  onAddSet: () {
                    context.read<SessionBloc>().add(AddSet(exerciseLog.id));
                  },
                  onRemoveSet: (setNumber) {
                    context.read<SessionBloc>().add(
                      RemoveSet(
                        exerciseLogId: exerciseLog.id,
                        setNumber: setNumber,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: _showAbandonDialog,
                    child: const Text('Abandon'),
                  ),
                  FilledButton(
                    onPressed: () => _showFinishDialog(state),
                    child: const Text('Finish'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestTimerAppBarAction(SessionActive state) {
    final remaining = state.restRemainingSeconds;
    final total = state.session.restDurationSeconds;
    if (remaining == null || total == null || remaining <= 0) {
      return const SizedBox.shrink();
    }

    return RestTimerPill(
      remainingSeconds: remaining,
      totalSeconds: total,
      onTap: () => _showRestTimerSheet(state),
    );
  }

  void _showRestTimerSheet(SessionActive state) {
    final bloc = context.read<SessionBloc>();

    void handleAdjust(int seconds) {
      final current = state.session.restDurationSeconds ?? 90;
      final newDuration = (current + seconds).clamp(15, 600);
      bloc.add(AdjustRestDuration(newDuration));
    }

    void handleSkip() {
      bloc.add(const SkipRest());
      // Let the BlocListener handle the pop to avoid double-popping
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      builder: (_) {
        return BlocListener<SessionBloc, SessionState>(
          listener: (ctx, currentState) {
            if (!ModalRoute.of(ctx)!.isCurrent) return;

            if (currentState is! SessionActive) {
              Navigator.of(ctx).pop();
              return;
            }
            final rem = currentState.restRemainingSeconds;
            if (rem == null || rem <= 0) {
              Navigator.of(ctx).pop();
            }
          },
          child: BlocBuilder<SessionBloc, SessionState>(
            builder: (ctx, currentState) {
              if (currentState is! SessionActive) {
                return const SizedBox.shrink();
              }

              final rem = currentState.restRemainingSeconds;
              final tot = currentState.session.restDurationSeconds;
              if (rem == null || tot == null || rem <= 0) {
                return const SizedBox.shrink();
              }

              return FractionallySizedBox(
                heightFactor: 0.5,
                child: SingleChildScrollView(
                  child: RestTimerControls(
                    remainingSeconds: rem,
                    totalSeconds: tot,
                    onDecrement: () => handleAdjust(-15),
                    onIncrement: () => handleAdjust(15),
                    onSkip: handleSkip,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ExerciseCard extends StatefulWidget {
  final ExerciseLog exerciseLog;
  final Function(int setNumber, int reps, double weight) onSetComplete;
  final Function(int setNumber) onUndoComplete;
  final VoidCallback onAddSet;
  final Function(int setNumber) onRemoveSet;

  const _ExerciseCard({
    required this.exerciseLog,
    required this.onSetComplete,
    required this.onUndoComplete,
    required this.onAddSet,
    required this.onRemoveSet,
  });

  @override
  State<_ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<_ExerciseCard> {
  late List<TextEditingController> _repsControllers;
  late List<TextEditingController> _weightControllers;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  @override
  void didUpdateWidget(_ExerciseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final countChanged =
        oldWidget.exerciseLog.setLogs.length !=
        widget.exerciseLog.setLogs.length;
    final completedChanged =
        oldWidget.exerciseLog.setLogs
            .map((s) => s.completed)
            .toList()
            .toString() !=
        widget.exerciseLog.setLogs.map((s) => s.completed).toList().toString();
    if (countChanged || completedChanged) {
      _disposeControllers();
      _initControllers();
    }
  }

  void _initControllers() {
    _repsControllers = widget.exerciseLog.setLogs.map((s) {
      return TextEditingController(text: s.actualReps.toString());
    }).toList();
    _weightControllers = widget.exerciseLog.setLogs.map((s) {
      return TextEditingController(
        text: s.actualWeight > 0 ? s.actualWeight.toString() : '',
      );
    }).toList();
  }

  void _disposeControllers() {
    for (var c in _repsControllers) {
      c.dispose();
    }
    for (var c in _weightControllers) {
      c.dispose();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = widget.exerciseLog.setLogs
        .where((s) => s.completed)
        .length;
    final totalCount = widget.exerciseLog.setLogs.length;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.exerciseLog.exerciseName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '$completedCount / $totalCount sets',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...widget.exerciseLog.setLogs.map((setLog) {
            final index = setLog.setNumber - 1;
            return _SetRow(
              setLog: setLog,
              repsController: _repsControllers[index],
              weightController: _weightControllers[index],
              canRemove: widget.exerciseLog.setLogs.length > 1,
              onComplete: () {
                final reps =
                    int.tryParse(_repsControllers[index].text) ??
                    setLog.targetReps;
                final weight =
                    double.tryParse(_weightControllers[index].text) ??
                    setLog.targetWeight;
                widget.onSetComplete(setLog.setNumber, reps, weight);
              },
              onUndo: () => widget.onUndoComplete(setLog.setNumber),
              onRemove: () => widget.onRemoveSet(setLog.setNumber),
            );
          }),
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextButton.icon(
              onPressed: widget.onAddSet,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Set'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  final SetLog setLog;
  final TextEditingController repsController;
  final TextEditingController weightController;
  final VoidCallback onComplete;
  final VoidCallback onUndo;
  final bool canRemove;
  final VoidCallback onRemove;

  const _SetRow({
    required this.setLog,
    required this.repsController,
    required this.weightController,
    required this.onComplete,
    required this.onUndo,
    required this.canRemove,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(
              'Set ${setLog.setNumber}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: TextField(
              controller: weightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                hintText: 'kg',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
              ),
              enabled: !setLog.completed,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 4),
          const Text('×', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 4),
          SizedBox(
            width: 70,
            child: TextField(
              controller: repsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'reps',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
              ),
              enabled: !setLog.completed,
              textAlign: TextAlign.center,
            ),
          ),
          const Spacer(),
          if (setLog.completed)
            IconButton(
              icon: Icon(Icons.undo, color: AppTheme.brandAccent),
              onPressed: onUndo,
              tooltip: 'Undo',
            )
          else
            IconButton(icon: const Icon(Icons.check), onPressed: onComplete),
          if (canRemove)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: onRemove,
              color: Theme.of(context).colorScheme.error,
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}
