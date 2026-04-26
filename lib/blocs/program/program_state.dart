import 'package:equatable/equatable.dart';
import '../../models/models.dart';

abstract class ProgramState extends Equatable {
  const ProgramState();

  @override
  List<Object?> get props => [];
}

class ProgramInitial extends ProgramState {
  const ProgramInitial();
}

class ProgramLoading extends ProgramState {
  const ProgramLoading();
}

class ProgramLoaded extends ProgramState {
  final List<Program> programs;

  const ProgramLoaded(this.programs);

  @override
  List<Object?> get props => [programs];
}

class ProgramError extends ProgramState {
  final String message;

  const ProgramError(this.message);

  @override
  List<Object?> get props => [message];
}
