import 'package:equatable/equatable.dart';

class ExerciseSet extends Equatable {
  final String id;
  final int reps;
  final double? weight;

  const ExerciseSet({required this.id, required this.reps, this.weight});

  factory ExerciseSet.fromJson(Map<String, dynamic> json) {
    return ExerciseSet(
      id: json['id'] as String,
      reps: json['reps'] as int,
      weight: json['weight'] as double?,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'reps': reps, 'weight': weight};
  }

  ExerciseSet copyWith({String? id, int? reps, double? weight}) {
    return ExerciseSet(
      id: id ?? this.id,
      reps: reps ?? this.reps,
      weight: weight ?? this.weight,
    );
  }

  @override
  List<Object?> get props => [id, reps, weight];
}
