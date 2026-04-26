import 'package:equatable/equatable.dart';

class Exercise extends Equatable {
  final String id;
  final String name;
  final int targetSets;
  final int targetReps;
  final double? targetWeight;

  const Exercise({
    required this.id,
    required this.name,
    required this.targetSets,
    required this.targetReps,
    this.targetWeight,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'] as String,
      name: json['name'] as String,
      targetSets: json['targetSets'] as int,
      targetReps: json['targetReps'] as int,
      targetWeight: json['targetWeight'] as double?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'targetSets': targetSets,
      'targetReps': targetReps,
      'targetWeight': targetWeight,
    };
  }

  Exercise copyWith({
    String? id,
    String? name,
    int? targetSets,
    int? targetReps,
    double? targetWeight,
  }) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      targetWeight: targetWeight ?? this.targetWeight,
    );
  }

  @override
  List<Object?> get props => [id, name, targetSets, targetReps, targetWeight];
}
