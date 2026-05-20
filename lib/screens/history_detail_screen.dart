import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../blocs/blocs.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../theme.dart';

class HistoryDetailScreen extends StatefulWidget {
  final String sessionId;
  final HistoryBloc? historyBloc;

  const HistoryDetailScreen({
    super.key,
    required this.sessionId,
    this.historyBloc,
  });

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  Session? _session;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final store = SqliteSessionStore();
      final session = await store.load(widget.sessionId);
      setState(() {
        _session = session;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _deleteSession() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text(
          'Are you sure you want to delete this session? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final store = SqliteSessionStore();
      await store.delete(widget.sessionId);
      widget.historyBloc?.add(const RefreshHistory());
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Session deleted')));
        context.pop();
      }
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    }
    return '${minutes}m ${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_session?.programName ?? 'Session'),
        actions: [
          TextButton.icon(
            onPressed: _deleteSession,
            icon: const Icon(Icons.delete),
            label: const Text('Delete'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadSession, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_session == null) {
      return const Center(child: Text('Session not found'));
    }

    final session = _session!;
    final dateFormat = DateFormat('MMMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');

    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        left: AppTheme.contentHorizontalPadding,
        right: AppTheme.contentHorizontalPadding,
        top: 16,
        bottom: AppTheme.bottomSafePadding + 80,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header info
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateFormat.format(session.startedAt),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeFormat.format(session.startedAt),
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Summary stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Summary',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _SummaryRow(
                    label: 'Duration',
                    value: _formatDuration(session.duration),
                  ),
                  _SummaryRow(
                    label: 'Exercises',
                    value: '${session.exerciseLogs.length}',
                  ),
                  _SummaryRow(
                    label: 'Total Sets',
                    value: '${session.totalSets}',
                  ),
                  _SummaryRow(
                    label: 'Total Reps',
                    value: '${session.totalReps}',
                  ),
                  _SummaryRow(
                    label: 'Total Volume',
                    value:
                        '${NumberFormat('#,###').format(session.totalVolume.round())} kg',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Exercises
          const Text(
            'Exercises',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...session.exerciseLogs.map((log) => _ExerciseCard(exerciseLog: log)),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final ExerciseLog exerciseLog;

  const _ExerciseCard({required this.exerciseLog});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              exerciseLog.exerciseName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            ...exerciseLog.setLogs.map((setLog) => _SetRow(setLog: setLog)),
          ],
        ),
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  final SetLog setLog;

  const _SetRow({required this.setLog});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: setLog.completed ? Colors.green : Colors.grey[300],
            ),
            child: setLog.completed
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Text(
            'Set ${setLog.setNumber}',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          Text(
            '${setLog.actualWeight} kg × ${setLog.actualReps} reps',
            style: TextStyle(color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }
}
