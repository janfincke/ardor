import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../blocs/blocs.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../theme.dart';

class SessionSummaryScreen extends StatefulWidget {
  final String sessionId;

  const SessionSummaryScreen({super.key, required this.sessionId});

  @override
  State<SessionSummaryScreen> createState() => _SessionSummaryScreenState();
}

class _SessionSummaryScreenState extends State<SessionSummaryScreen> {
  final _sessionRepository = SessionRepository();
  Session? _session;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    context.read<SessionBloc>().add(const ResetSession());
    _loadSession();
  }

  Future<void> _loadSession() async {
    final session = await _sessionRepository.getById(widget.sessionId);
    if (mounted) {
      setState(() {
        _session = session;
        _isLoading = false;
      });
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Summary')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Summary')),
        body: const Center(child: Text('Session not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Workout Complete!')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                left: AppTheme.contentHorizontalPadding,
                right: AppTheme.contentHorizontalPadding,
                top: 16,
                bottom: AppTheme.bottomSafePadding + 60,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.check_circle, size: 80, color: Colors.green[600]),
                  const SizedBox(height: 16),
                  Text(
                    _session!.programName,
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 32),
                  _StatCard(
                    icon: Icons.fitness_center,
                    label: 'Exercises',
                    value: '${_session!.exerciseLogs.length}',
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    icon: Icons.repeat,
                    label: 'Total Sets',
                    value: '${_session!.totalSets}',
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    icon: Icons.countertops,
                    label: 'Total Reps',
                    value: '${_session!.totalReps}',
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    icon: Icons.monitor_weight,
                    label: 'Total Volume',
                    value: '${_session!.totalVolume.toStringAsFixed(1)} kg',
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    icon: Icons.timer,
                    label: 'Duration',
                    value: _formatDuration(_session!.duration),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.home),
                label: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: Colors.grey[600])),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
