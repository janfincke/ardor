import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import 'exercise_set.dart';

class Exercise extends Equatable {
  final String id;
  final String name;
  final List<ExerciseSet> sets;
  final int restDurationSeconds;
  final bool usesDefaultRestDuration;

  const Exercise({
    required this.id,
    required this.name,
    required this.sets,
    this.restDurationSeconds = 90,
    this.usesDefaultRestDuration = true,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    List<ExerciseSet> parsedSets;
    if (json.containsKey('sets')) {
      parsedSets = (json['sets'] as List<dynamic>)
          .map((e) => ExerciseSet.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      // Migrate from old format
      final int targetSets = json['targetSets'] as int? ?? 1;
      final int targetReps = json['targetReps'] as int? ?? 10;
      final double? targetWeight = json['targetWeight'] as double?;
      parsedSets = List.generate(
        targetSets,
        (index) => ExerciseSet(
          id: const Uuid().v4(),
          reps: targetReps,
          weight: targetWeight,
        ),
      );
    }

    return Exercise(
      id: json['id'] as String,
      name: json['name'] as String,
      sets: parsedSets,
      restDurationSeconds: (json['restDurationSeconds'] as num?)?.toInt() ?? 90,
      usesDefaultRestDuration: json['usesDefaultRestDuration'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'sets': sets.map((e) => e.toJson()).toList(),
      'restDurationSeconds': restDurationSeconds,
      'usesDefaultRestDuration': usesDefaultRestDuration,
    };
  }

  Exercise copyWith({
    String? id,
    String? name,
    List<ExerciseSet>? sets,
    int? restDurationSeconds,
    bool? usesDefaultRestDuration,
  }) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      sets: sets ?? this.sets,
      restDurationSeconds: restDurationSeconds ?? this.restDurationSeconds,
      usesDefaultRestDuration:
          usesDefaultRestDuration ?? this.usesDefaultRestDuration,
    );
  }

  /// Resolves the effective rest duration, falling back to the global default
  /// when [usesDefaultRestDuration] is true.
  int resolveRestDurationSeconds(int globalDefault) =>
      usesDefaultRestDuration ? globalDefault : restDurationSeconds;

  @override
  List<Object?> get props => [
    id,
    name,
    sets,
    restDurationSeconds,
    usesDefaultRestDuration,
  ];
}
