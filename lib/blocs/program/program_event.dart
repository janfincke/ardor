import 'package:equatable/equatable.dart';
import '../../models/models.dart';

abstract class ProgramEvent extends Equatable {
  const ProgramEvent();

  @override
  List<Object?> get props => [];
}

class LoadPrograms extends ProgramEvent {
  const LoadPrograms();
}

class AddProgram extends ProgramEvent {
  final Program program;

  const AddProgram(this.program);

  @override
  List<Object?> get props => [program];
}

class UpdateProgram extends ProgramEvent {
  final Program program;

  const UpdateProgram(this.program);

  @override
  List<Object?> get props => [program];
}

class DeleteProgram extends ProgramEvent {
  final String programId;

  const DeleteProgram(this.programId);

  @override
  List<Object?> get props => [programId];
}

class RenameProgram extends ProgramEvent {
  final String programId;
  final String newName;

  const RenameProgram({required this.programId, required this.newName});

  @override
  List<Object?> get props => [programId, newName];
}
