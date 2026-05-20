import 'package:equatable/equatable.dart';

class SetLog extends Equatable {
  final String id;
  final int setNumber;
  final int targetReps;
  final int actualReps;
  final double targetWeight;
  final double actualWeight;
  final bool completed;
  final int actualRestSeconds;

  const SetLog({
    required this.id,
    required this.setNumber,
    required this.targetReps,
    required this.actualReps,
    required this.targetWeight,
    required this.actualWeight,
    required this.completed,
    this.actualRestSeconds = 0,
  });

  factory SetLog.fromJson(Map<String, dynamic> json) {
    return SetLog(
      id: json['id'] as String,
      setNumber: json['setNumber'] as int,
      targetReps: json['targetReps'] as int,
      actualReps: json['actualReps'] as int,
      targetWeight: (json['targetWeight'] as num).toDouble(),
      actualWeight: (json['actualWeight'] as num).toDouble(),
      completed: json['completed'] as bool,
      actualRestSeconds: (json['actualRestSeconds'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'setNumber': setNumber,
      'targetReps': targetReps,
      'actualReps': actualReps,
      'targetWeight': targetWeight,
      'actualWeight': actualWeight,
      'completed': completed,
      'actualRestSeconds': actualRestSeconds,
    };
  }

  SetLog copyWith({
    String? id,
    int? setNumber,
    int? targetReps,
    int? actualReps,
    double? targetWeight,
    double? actualWeight,
    bool? completed,
    int? actualRestSeconds,
  }) {
    return SetLog(
      id: id ?? this.id,
      setNumber: setNumber ?? this.setNumber,
      targetReps: targetReps ?? this.targetReps,
      actualReps: actualReps ?? this.actualReps,
      targetWeight: targetWeight ?? this.targetWeight,
      actualWeight: actualWeight ?? this.actualWeight,
      completed: completed ?? this.completed,
      actualRestSeconds: actualRestSeconds ?? this.actualRestSeconds,
    );
  }

  @override
  List<Object?> get props => [
    id,
    setNumber,
    targetReps,
    actualReps,
    targetWeight,
    actualWeight,
    completed,
    actualRestSeconds,
  ];
}
