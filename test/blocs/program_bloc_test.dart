import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:gym_session_tracker/blocs/program/program.dart';
import 'package:gym_session_tracker/models/models.dart';
import 'package:gym_session_tracker/repositories/repositories.dart';

class MockProgramRepository extends Mock implements ProgramRepository {}

void main() {
  late MockProgramRepository mockRepository;

  final testProgram = Program(
    id: 'p1',
    name: 'Push Day',
    exercises: const [
      Exercise(
        id: 'e1',
        name: 'Bench Press',
        targetSets: 3,
        targetReps: 10,
        targetWeight: 80.0,
      ),
    ],
    createdAt: DateTime(2024, 1, 15),
  );

  setUpAll(() {
    registerFallbackValue(testProgram);
  });

  setUp(() {
    mockRepository = MockProgramRepository();
  });

  group('ProgramBloc', () {
    blocTest<ProgramBloc, ProgramState>(
      'emits [ProgramLoading, ProgramLoaded] when LoadPrograms succeeds',
      build: () {
        when(
          () => mockRepository.getAll(),
        ).thenAnswer((_) async => [testProgram]);
        return ProgramBloc(programRepository: mockRepository);
      },
      act: (bloc) => bloc.add(const LoadPrograms()),
      expect: () => [
        const ProgramLoading(),
        ProgramLoaded([testProgram]),
      ],
    );

    blocTest<ProgramBloc, ProgramState>(
      'emits ProgramError when LoadPrograms fails',
      build: () {
        when(() => mockRepository.getAll()).thenThrow(Exception('DB error'));
        return ProgramBloc(programRepository: mockRepository);
      },
      act: (bloc) => bloc.add(const LoadPrograms()),
      expect: () => [const ProgramLoading(), isA<ProgramError>()],
    );

    blocTest<ProgramBloc, ProgramState>(
      'emits [ProgramLoaded] with new program when AddProgram succeeds',
      build: () {
        when(() => mockRepository.create(any())).thenAnswer((_) async {});
        when(
          () => mockRepository.getAll(),
        ).thenAnswer((_) async => [testProgram]);
        return ProgramBloc(programRepository: mockRepository);
      },
      act: (bloc) => bloc.add(AddProgram(testProgram)),
      expect: () => [
        ProgramLoaded([testProgram]),
      ],
    );

    blocTest<ProgramBloc, ProgramState>(
      'removes program from list when DeleteProgram succeeds',
      build: () {
        when(() => mockRepository.delete(any())).thenAnswer((_) async {});
        return ProgramBloc(programRepository: mockRepository);
      },
      seed: () => ProgramLoaded([testProgram]),
      act: (bloc) => bloc.add(const DeleteProgram('p1')),
      expect: () => [ProgramLoaded([])],
    );

    blocTest<ProgramBloc, ProgramState>(
      'emits updated program when RenameProgram succeeds',
      build: () {
        when(() => mockRepository.update(any())).thenAnswer((_) async {});
        return ProgramBloc(programRepository: mockRepository);
      },
      seed: () => ProgramLoaded([testProgram]),
      act: (bloc) =>
          bloc.add(const RenameProgram(programId: 'p1', newName: 'Pull Day')),
      expect: () => [
        ProgramLoaded([testProgram.copyWith(name: 'Pull Day')]),
      ],
    );

    blocTest<ProgramBloc, ProgramState>(
      'emits ProgramError when RenameProgram fails',
      build: () {
        when(
          () => mockRepository.update(any()),
        ).thenThrow(Exception('DB error'));
        return ProgramBloc(programRepository: mockRepository);
      },
      seed: () => ProgramLoaded([testProgram]),
      act: (bloc) =>
          bloc.add(const RenameProgram(programId: 'p1', newName: 'Pull Day')),
      expect: () => [isA<ProgramError>()],
    );

    test('initial state is ProgramInitial', () {
      final bloc = ProgramBloc(programRepository: mockRepository);
      expect(bloc.state, const ProgramInitial());
    });
  });
}
