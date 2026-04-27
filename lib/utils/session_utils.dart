import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../blocs/blocs.dart';

/// Returns the number of incomplete sets in the active session.
int unfinishedSetCount(SessionActive state) {
  return state.session.exerciseLogs
      .expand((e) => e.setLogs)
      .where((s) => !s.completed)
      .length;
}

/// Returns true if any set is not yet completed.
bool hasUnfinishedSets(SessionActive state) => unfinishedSetCount(state) > 0;

Future<void> handleStartSession(BuildContext context, String programId) async {
  final sessionBloc = context.read<SessionBloc>();
  final state = sessionBloc.state;

  if (state is SessionActive) {
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Active Session'),
        content: const Text(
          'You already have an active session. Switch to it, finish it, or abandon it?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('cancel'),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('switch'),
            child: const Text('Switch to Active'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('finish'),
            child: const Text('Finish & Start New'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('abandon'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Abandon & Start New'),
          ),
        ],
      ),
    );

    if (!context.mounted) return;

    if (action == 'switch') {
      context.push('/session');
    } else if (action == 'finish') {
      sessionBloc.add(const FinishSession());
      await sessionBloc.stream.firstWhere(
        (s) =>
            s is SessionCompleted || s is SessionInitial || s is SessionError,
      );
      if (!context.mounted) return;
      context.push('/session?programId=$programId');
    } else if (action == 'abandon') {
      sessionBloc.add(const AbortSession());
      context.push('/session?programId=$programId');
    }
  } else {
    context.push('/session?programId=$programId');
  }
}
