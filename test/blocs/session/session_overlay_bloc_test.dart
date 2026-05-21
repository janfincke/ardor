import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ardor/blocs/session/session.dart';
import 'package:ardor/models/models.dart';
import 'package:ardor/repositories/repositories.dart';
import 'package:go_router/go_router.dart';

import 'fake_timer.dart';

class MockSessionStore extends Mock implements SessionStore {}

class MockGoRouter extends Mock implements GoRouter {}

class FakeSession extends Fake implements Session {}

class FakeExerciseLog extends Fake implements ExerciseLog {}

class FakeSetLog extends Fake implements SetLog {}

void main() {
  late MockSessionStore mockStore;
  late MockGoRouter mockRouter;
  late SessionBloc sessionBloc;

  setUpAll(() {
    registerFallbackValue(FakeSession());
    registerFallbackValue(FakeExerciseLog());
    registerFallbackValue(FakeSetLog());
  });

  setUp(() {
    mockStore = MockSessionStore();
    mockRouter = MockGoRouter();

    when(() => mockStore.save(any())).thenAnswer((_) async {});
    when(() => mockStore.delete(any())).thenAnswer((_) async {});
  });

  SessionBloc createSessionBloc({SessionState? seed}) {
    final bloc = SessionBloc(sessionStore: mockStore, timerPort: FakeTimer());
    if (seed != null) {
      bloc.emit(seed);
    }
    return bloc;
  }

  final testSession = Session(
    id: 'session1',
    programId: 'p1',
    programName: 'Push Day',
    startedAt: DateTime(2024, 1, 15, 10, 0),
    exerciseLogs: [],
  );

  group('SessionOverlayBloc route awareness', () {
    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'emits OverlayVisible when route not /session and SessionActive',
      build: () {
        sessionBloc = createSessionBloc(
          seed: SessionActive(session: testSession, elapsedSeconds: 0),
        );
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const RouteChanged('/')),
      expect: () => [
        isA<OverlayVisible>().having(
          (s) => s.session.session.programName,
          'programName',
          'Push Day',
        ),
      ],
    );

    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'emits OverlayHidden when route is /session',
      build: () {
        sessionBloc = createSessionBloc(
          seed: SessionActive(session: testSession, elapsedSeconds: 0),
        );
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const RouteChanged('/session')),
      expect: () => [const OverlayHidden()],
    );

    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'emits OverlayHidden when not SessionActive regardless of route',
      build: () {
        sessionBloc = createSessionBloc();
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const RouteChanged('/')),
      expect: () => [const OverlayHidden()],
    );
  });

  group('SessionOverlayBloc finish', () {
    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'emits OverlayHidden and navigates to summary on successful finish',
      build: () {
        sessionBloc = createSessionBloc(
          seed: SessionActive(session: testSession, elapsedSeconds: 120),
        );
        when(() => mockRouter.push(any<String>())).thenAnswer((_) async {
          return null;
        });
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const FinishRequested()),
      wait: const Duration(milliseconds: 100),
      expect: () => [const OverlayHidden()],
      verify: (_) {
        verify(() => mockRouter.push('/session/summary/session1')).called(1);
      },
    );

    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'does nothing when not SessionActive on FinishRequested',
      build: () {
        sessionBloc = createSessionBloc();
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const FinishRequested()),
      expect: () => [],
    );

    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'emits OverlayError when save fails during finish',
      build: () {
        when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
        sessionBloc = createSessionBloc(
          seed: SessionActive(session: testSession, elapsedSeconds: 120),
        );
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const FinishRequested()),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<OverlayError>().having(
          (s) => s.message,
          'message',
          contains('Failed to finish'),
        ),
      ],
    );
  });

  group('SessionOverlayBloc retry', () {
    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'RetryFinish retries finish and emits OverlayHidden on success',
      seed: () => OverlayError('Previous error', session: testSession),
      build: () {
        when(() => mockStore.save(any())).thenAnswer((_) async {});
        when(() => mockRouter.push(any<String>())).thenAnswer((_) async {
          return null;
        });
        sessionBloc = createSessionBloc(
          seed: SessionActive(session: testSession, elapsedSeconds: 120),
        );
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const RetryFinish()),
      wait: const Duration(milliseconds: 100),
      expect: () => [const OverlayHidden()],
    );

    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'RetryFinish emits OverlayError again if retry also fails',
      seed: () => OverlayError('Previous error', session: testSession),
      build: () {
        when(() => mockStore.save(any())).thenThrow(Exception('DB error'));
        sessionBloc = createSessionBloc(
          seed: SessionActive(session: testSession, elapsedSeconds: 120),
        );
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const RetryFinish()),
      wait: const Duration(milliseconds: 100),
      expect: () => [isA<OverlayError>()],
    );
  });

  group('SessionOverlayBloc abandon', () {
    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'emits OverlayHidden and navigates to / on abandon',
      build: () {
        when(() => mockRouter.go(any<String>())).thenAnswer((_) {});
        sessionBloc = createSessionBloc(
          seed: SessionActive(session: testSession, elapsedSeconds: 120),
        );
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const AbandonRequested()),
      wait: const Duration(milliseconds: 100),
      expect: () => [const OverlayHidden()],
      verify: (_) {
        verify(() => mockRouter.go('/')).called(1);
        verify(() => mockStore.delete('session1')).called(1);
      },
    );

    blocTest<SessionOverlayBloc, SessionOverlayState>(
      'does nothing when not SessionActive on AbandonRequested',
      build: () {
        sessionBloc = createSessionBloc();
        return SessionOverlayBloc(
          sessionBloc: sessionBloc,
          sessionStore: mockStore,
          router: mockRouter,
        );
      },
      act: (bloc) => bloc.add(const AbandonRequested()),
      expect: () => [],
    );
  });
}
