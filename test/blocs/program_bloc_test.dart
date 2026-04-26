import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ardor/blocs/program/program.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';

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
        sets: [
          ExerciseSet(id: 'set1', reps: 10, weight: 80.0),
          ExerciseSet(id: 'set2', reps: 10, weight: 80.0),
          ExerciseSet(id: 'set3', reps: 10, weight: 80.0),
        ],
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
        return ProgramBloc(programRepository: mockRepository);
      },
      act: (bloc) => bloc.add(AddProgram(testProgram)),
      expect: () => [
        ProgramLoaded([testProgram]),
      ],
      verify: (_) => verify(() => mockRepository.create(any())).called(1),
    );

    blocTest<ProgramBloc, ProgramState>(
      'emits ProgramError when AddProgram create fails',
      build: () {
        when(
          () => mockRepository.create(any()),
        ).thenThrow(Exception('DB error'));
        return ProgramBloc(programRepository: mockRepository);
      },
      act: (bloc) => bloc.add(AddProgram(testProgram)),
      expect: () => [isA<ProgramError>()],
    );

    blocTest<ProgramBloc, ProgramState>(
      'emits [ProgramLoaded] with updated program when UpdateProgram succeeds',
      build: () {
        when(() => mockRepository.update(any())).thenAnswer((_) async {});
        return ProgramBloc(programRepository: mockRepository);
      },
      seed: () => ProgramLoaded([testProgram]),
      act: (bloc) {
        final updated = Program(
          id: 'p1',
          name: 'Push Day v2',
          exercises: testProgram.exercises,
          createdAt: testProgram.createdAt,
        );
        bloc.add(UpdateProgram(updated));
      },
      expect: () => [
        isA<ProgramLoaded>().having(
          (s) => s.programs.first.name,
          'name',
          'Push Day v2',
        ),
      ],
      verify: (_) => verify(() => mockRepository.update(any())).called(1),
    );

    blocTest<ProgramBloc, ProgramState>(
      'emits ProgramError when UpdateProgram update fails',
      build: () {
        when(
          () => mockRepository.update(any()),
        ).thenThrow(Exception('DB error'));
        return ProgramBloc(programRepository: mockRepository);
      },
      seed: () => ProgramLoaded([testProgram]),
      act: (bloc) => bloc.add(UpdateProgram(testProgram)),
      expect: () => [isA<ProgramError>()],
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

    test('initial state is ProgramInitial', () {
      final bloc = ProgramBloc(programRepository: mockRepository);
      expect(bloc.state, const ProgramInitial());
    });
  });
}
