import 'package:flutter_test/flutter_test.dart';
import 'package:zakovat_club/data/data.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/models/models.dart';

void main() {
  final now = DateTime(2026, 12, 10, 12);
  late MockStore store;

  setUp(() => store = MockStore.seeded(now: now, latency: Duration.zero));
  tearDown(() => store.dispose());

  group('seed', () {
    test('has the amounts from the plan', () {
      final users = store.users.values;
      expect(users.where((u) => u.isCoordinator), hasLength(2));
      expect(users.where((u) => !u.isCoordinator), hasLength(20));
      expect(store.teams, hasLength(5));
      expect(store.questions, hasLength(30));

      final games = store.games.values;
      expect(games, hasLength(6));
      expect(games.where((g) => g.status == GameStatus.upcoming), hasLength(2));
      expect(games.where((g) => g.status == GameStatus.live), hasLength(1));
      expect(games.where((g) => g.status == GameStatus.finished), hasLength(3));
    });

    test('everything points to things that exist', () {
      for (final team in store.teams.values) {
        expect(team.memberIds, contains(team.captainId));
        for (final id in team.memberIds) {
          expect(store.users[id]?.teamId, team.id, reason: '$id in ${team.id}');
        }
      }
      for (final game in store.games.values) {
        for (final id in game.registeredTeamIds) {
          expect(store.teams, contains(id));
        }
        for (final rounds in game.scores.values) {
          expect(rounds.length, lessThanOrEqualTo(game.roundCount));
        }
      }
      for (final q in store.questions.values) {
        expect(store.games, contains(q.gameId));
        expect(q.round, inInclusiveRange(1, store.games[q.gameId]!.roundCount));
      }
    });

    test('upcoming games are in the future, one is full', () {
      final upcoming = store.games.values.where(
        (g) => g.status == GameStatus.upcoming,
      );
      expect(upcoming.every((g) => g.startTime.isAfter(now)), isTrue);
      expect(upcoming.where((g) => g.isFull), hasLength(1));
      expect(upcoming.where((g) => g.registrationOpenAt(now)), hasLength(1));
    });
  });

  group('auth', () {
    late MockAuthRepository auth;
    setUp(() => auth = MockAuthRepository(store));

    test('sign in with a seeded account', () async {
      final user = await auth.signIn('240101', Seed.password);
      expect(user.name, 'Aziza Karimova');
      expect(auth.currentUser?.id, user.id);
    });

    test('wrong password throws a readable error', () async {
      await expectLater(
        auth.signIn('240101', 'nope'),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.message,
            'message',
            'Wrong student ID or password',
          ),
        ),
      );
    });

    test('sign up creates a student and blocks a taken ID', () async {
      final user = await auth.signUp(
        name: 'New Student',
        faculty: 'Physics',
        studentId: '240199',
        contact: '@new',
        password: 'secret1',
      );
      expect(user.role, Role.student);
      expect(auth.currentUser?.studentId, '240199');

      await auth.signOut();
      expect(auth.currentUser, isNull);
      expect(await auth.signIn('240199', 'secret1'), isNotNull);

      expect(
        auth.signUp(
          name: 'Copy',
          faculty: 'Physics',
          studentId: '240199',
          contact: '',
          password: 'x',
        ),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('authStateChanges follows sign in and out', () async {
      final states = <String?>[];
      final sub = auth.authStateChanges().listen((u) => states.add(u?.id));
      await pumpEventQueue();

      await auth.signIn('100001', Seed.password);
      await pumpEventQueue();
      await auth.signOut();
      await pumpEventQueue();

      expect(states, [null, 'c1', null]);
      await sub.cancel();
    });

    test('getUsers keeps order and skips unknown ids', () async {
      final users = await auth.getUsers(['u03', 'nope', 'u01']);
      expect(users.map((u) => u.id), ['u03', 'u01']);
    });
  });

  group('games', () {
    late MockGameRepository games;
    setUp(() => games = MockGameRepository(store, clock: () => now));

    test('watchGames is sorted by start time and updates', () async {
      final first = await games.watchGames().first;
      expect(first.first.id, 'g6');
      expect(first.last.id, 'g2');

      final next = games.watchGames().skip(1).first;
      await games.setScore('g3', 't5', 2, 4);
      final updated = await next;
      expect(updated.firstWhere((g) => g.id == 'g3').totalFor('t5'), 6);
    });

    test('register into an open game', () async {
      await games.registerTeam('g1', 't4');
      expect(store.games['g1']!.registeredTeamIds, contains('t4'));
    });

    test('register refuses full, closed and duplicate', () async {
      expect(
        games.registerTeam('g2', 't5'),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.message,
            'message',
            'Sorry, this game is full',
          ),
        ),
      );
      expect(
        games.registerTeam('g3', 't5'),
        throwsA(isA<RepositoryException>()),
      );
      expect(
        games.registerTeam('g1', 't1'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('setScore pads missing rounds and rejects bad input', () async {
      await games.setScore('g3', 't1', 3, 2);
      expect(store.games['g3']!.scores['t1'], [4, 2, 2]);

      await games.unregisterTeam('g3', 't1');
      await games.setScore('g3', 't1', 3, 5);
      expect(store.games['g3']!.scores['t1'], [0, 0, 5]);

      expect(
        games.setScore('g3', 't1', 4, 1),
        throwsA(isA<RepositoryException>()),
      );
      expect(
        games.setScore('g3', 't1', 1, -1),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('delete removes the game and its questions', () async {
      await games.deleteGame('g4');
      expect(store.games, isNot(contains('g4')));
      expect(store.questions.values.where((q) => q.gameId == 'g4'), isEmpty);
    });
  });

  group('teams and questions', () {
    test('team names are unique, ignoring case', () async {
      final teams = MockTeamRepository(store);
      final team = await teams.createTeam(
        const Team(id: '', name: ' Yangi ', captainId: 'u18'),
      );
      expect(team.name, 'Yangi');
      expect(team.id, isNotEmpty);
      expect(
        teams.createTeam(const Team(id: '', name: 'chaqmoq', captainId: 'u19')),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('questions filter by game, sorted by round', () async {
      final questions = MockQuestionRepository(store);
      final list = await questions.watchQuestions(gameId: 'g3').first;
      expect(list, hasLength(6));
      expect(list.map((q) => q.round), [1, 1, 2, 2, 3, 3]);
      expect(await questions.watchQuestions(gameId: 'g6').first, isEmpty);
    });
  });
}
