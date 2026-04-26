import 'package:equatable/equatable.dart';
import 'set_log.dart';

class ExerciseLog extends Equatable {
  final String id;
  final String exerciseId;
  final String exerciseName;
  final int targetSets;
  final int targetReps;
  final double targetWeight;
  final List<SetLog> setLogs;

  const ExerciseLog({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.targetSets,
    required this.targetReps,
    required this.targetWeight,
    required this.setLogs,
  });

  int get completedSets => setLogs.where((s) => s.completed).length;

  double get volume => setLogs
      .where((s) => s.completed)
      .fold(0.0, (sum, s) => sum + (s.actualWeight * s.actualReps));

  factory ExerciseLog.fromJson(Map<String, dynamic> json) {
    return ExerciseLog(
      id: json['id'] as String,
      exerciseId: json['exerciseId'] as String,
      exerciseName: json['exerciseName'] as String,
      targetSets: json['targetSets'] as int,
      targetReps: json['targetReps'] as int,
      targetWeight: (json['targetWeight'] as num).toDouble(),
      setLogs: (json['setLogs'] as List<dynamic>)
          .map((e) => SetLog.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'targetSets': targetSets,
      'targetReps': targetReps,
      'targetWeight': targetWeight,
      'setLogs': setLogs.map((e) => e.toJson()).toList(),
    };
  }

  ExerciseLog copyWith({
    String? id,
    String? exerciseId,
    String? exerciseName,
    int? targetSets,
    int? targetReps,
    double? targetWeight,
    List<SetLog>? setLogs,
  }) {
    return ExerciseLog(
      id: id ?? this.id,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      targetWeight: targetWeight ?? this.targetWeight,
      setLogs: setLogs ?? this.setLogs,
    );
  }

  @override
  List<Object?> get props => [
    id,
    exerciseId,
    exerciseName,
    targetSets,
    targetReps,
    targetWeight,
    setLogs,
  ];
}
