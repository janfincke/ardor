import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/repositories.dart';
import 'program_event.dart';
import 'program_state.dart';

class ProgramBloc extends Bloc<ProgramEvent, ProgramState> {
  final ProgramRepository _programRepository;

  ProgramBloc({ProgramRepository? programRepository})
    : _programRepository = programRepository ?? ProgramRepository(),
      super(const ProgramInitial()) {
    on<LoadPrograms>(_onLoadPrograms);
    on<AddProgram>(_onAddProgram);
    on<UpdateProgram>(_onUpdateProgram);
    on<DeleteProgram>(_onDeleteProgram);
  }

  Future<void> _onLoadPrograms(
    LoadPrograms event,
    Emitter<ProgramState> emit,
  ) async {
    emit(const ProgramLoading());
    try {
      final programs = await _programRepository.getAll();
      emit(ProgramLoaded(programs));
    } catch (e) {
      emit(ProgramError('Failed to load programs: ${e.toString()}'));
    }
  }

  Future<void> _onAddProgram(
    AddProgram event,
    Emitter<ProgramState> emit,
  ) async {
    try {
      await _programRepository.create(event.program);
      final currentState = state;
      if (currentState is ProgramLoaded) {
        emit(ProgramLoaded([...currentState.programs, event.program]));
      } else {
        emit(ProgramLoaded([event.program]));
      }
    } catch (e) {
      emit(ProgramError('Failed to save program: ${e.toString()}'));
    }
  }

  Future<void> _onUpdateProgram(
    UpdateProgram event,
    Emitter<ProgramState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ProgramLoaded) return;
    try {
      await _programRepository.update(event.program);
      final updatedPrograms = currentState.programs.map((p) {
        return p.id == event.program.id ? event.program : p;
      }).toList();
      emit(ProgramLoaded(updatedPrograms));
    } catch (e) {
      emit(ProgramError('Failed to update program: ${e.toString()}'));
    }
  }

  Future<void> _onDeleteProgram(
    DeleteProgram event,
    Emitter<ProgramState> emit,
  ) async {
    final currentState = state;
    if (currentState is ProgramLoaded) {
      try {
        await _programRepository.delete(event.programId);
        final updatedPrograms = currentState.programs
            .where((p) => p.id != event.programId)
            .toList();
        emit(ProgramLoaded(updatedPrograms));
      } catch (e) {
        emit(ProgramError('Failed to delete program: ${e.toString()}'));
      }
    }
  }
}
