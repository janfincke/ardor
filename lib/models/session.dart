import 'package:equatable/equatable.dart';
import 'exercise_log.dart';

class Session extends Equatable {
  final String id;
  final String programId;
  final String programName;
  final DateTime startedAt;
  final DateTime? completedAt;
  final List<ExerciseLog> exerciseLogs;
  final DateTime? restStartedAt;
  final int? restDurationSeconds;

  const Session({
    required this.id,
    required this.programId,
    required this.programName,
    required this.startedAt,
    this.completedAt,
    required this.exerciseLogs,
    this.restStartedAt,
    this.restDurationSeconds,
  });

  bool get isCompleted => completedAt != null;

  int get totalSets => exerciseLogs.fold(0, (sum, e) => sum + e.completedSets);

  int get totalReps => exerciseLogs.fold(
    0,
    (sum, e) =>
        sum +
        e.setLogs
            .where((s) => s.completed)
            .fold(0, (s, log) => s + log.actualReps),
  );

  double get totalVolume => exerciseLogs.fold(0.0, (sum, e) => sum + e.volume);

  Duration get duration {
    final end = completedAt ?? DateTime.now();
    return end.difference(startedAt);
  }

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      id: json['id'] as String,
      programId: json['programId'] as String,
      programName: json['programName'] as String,
      startedAt: DateTime.fromMillisecondsSinceEpoch(json['startedAt'] as int),
      completedAt: json['completedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['completedAt'] as int)
          : null,
      exerciseLogs: (json['exerciseLogs'] as List<dynamic>)
          .map((e) => ExerciseLog.fromJson(e as Map<String, dynamic>))
          .toList(),
      restStartedAt: json['restStartedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['restStartedAt'] as int)
          : null,
      restDurationSeconds: (json['restDurationSeconds'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'programId': programId,
      'programName': programName,
      'startedAt': startedAt.millisecondsSinceEpoch,
      'completedAt': completedAt?.millisecondsSinceEpoch,
      'exerciseLogs': exerciseLogs.map((e) => e.toJson()).toList(),
      'restStartedAt': restStartedAt?.millisecondsSinceEpoch,
      'restDurationSeconds': restDurationSeconds,
    };
  }

  Session copyWith({
    String? id,
    String? programId,
    String? programName,
    DateTime? startedAt,
    DateTime? completedAt,
    List<ExerciseLog>? exerciseLogs,
    DateTime? restStartedAt,
    int? restDurationSeconds,
  }) {
    return Session(
      id: id ?? this.id,
      programId: programId ?? this.programId,
      programName: programName ?? this.programName,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      exerciseLogs: exerciseLogs ?? this.exerciseLogs,
      restStartedAt: restStartedAt ?? this.restStartedAt,
      restDurationSeconds: restDurationSeconds ?? this.restDurationSeconds,
    );
  }

  @override
  List<Object?> get props => [
    id,
    programId,
    programName,
    startedAt,
    completedAt,
    exerciseLogs,
    restStartedAt,
    restDurationSeconds,
  ];
}
