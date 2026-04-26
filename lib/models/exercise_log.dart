import 'package:equatable/equatable.dart';
import 'set_log.dart';

class ExerciseLog extends Equatable {
  final String id;
  final String exerciseId;
  final String exerciseName;
  final List<SetLog> setLogs;

  const ExerciseLog({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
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
      'setLogs': setLogs.map((e) => e.toJson()).toList(),
    };
  }

  ExerciseLog copyWith({
    String? id,
    String? exerciseId,
    String? exerciseName,
    List<SetLog>? setLogs,
  }) {
    return ExerciseLog(
      id: id ?? this.id,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      setLogs: setLogs ?? this.setLogs,
    );
  }

  @override
  List<Object?> get props => [id, exerciseId, exerciseName, setLogs];
}
