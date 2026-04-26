import 'package:equatable/equatable.dart';

class SetLog extends Equatable {
  final String id;
  final int setNumber;
  final int targetReps;
  final int actualReps;
  final double targetWeight;
  final double actualWeight;
  final bool completed;

  const SetLog({
    required this.id,
    required this.setNumber,
    required this.targetReps,
    required this.actualReps,
    required this.targetWeight,
    required this.actualWeight,
    required this.completed,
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
  }) {
    return SetLog(
      id: id ?? this.id,
      setNumber: setNumber ?? this.setNumber,
      targetReps: targetReps ?? this.targetReps,
      actualReps: actualReps ?? this.actualReps,
      targetWeight: targetWeight ?? this.targetWeight,
      actualWeight: actualWeight ?? this.actualWeight,
      completed: completed ?? this.completed,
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
  ];
}
