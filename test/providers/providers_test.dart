import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zakovat_club/data/data.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/providers/providers.dart';

const pw = Seed.password;

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer.test(
      overrides: [
        mockStoreProvider.overrideWithValue(
          MockStore.seeded(latency: Duration.zero),
        ),
      ],
    );
    // keep the stream providers alive like a screen would
    for (final p in [authProvider, teamsProvider, gamesProvider]) {
      container.listen(p, (_, _) {});
    }
  });

  Future<void> settle() => pumpEventQueue();

  AuthNotifier auth() => container.read(authProvider.notifier);
  TeamsNotifier teams() => container.read(teamsProvider.notifier);
  GamesNotifier games() => container.read(gamesProvider.notifier);

  Future<void> logIn(String studentId) async {
    await auth().signIn(studentId, pw);
    await settle();
  }

  Game game(String id) =>
      container.read(gamesProvider).value!.firstWhere((g) => g.id == id);

  Matcher throwsMessage(String message) => throwsA(
    isA<RepositoryException>().having((e) => e.message, 'message', message),
  );

  group('auth', () {
    test('sign in, update contact, sign out', () async {
      await settle();
      expect(container.read(authProvider).value, isNull);

      await logIn('240101');
      expect(container.read(authProvider).value?.name, 'Aziza Karimova');

      await auth().updateContact(' @aziza_new ');
      await settle();
      expect(container.read(authProvider).value?.contact, '@aziza_new');

      await auth().signOut();
      await settle();
      expect(container.read(authProvider).value, isNull);
    });

    test('methods that need a user say so', () async {
      expect(auth().updateContact('x'), throwsMessage('Please log in first'));
    });
  });

  group('teams', () {
    test('create, accept invite, captain leaves', () async {
      await logIn('240118');
      final team = await teams().createTeam('Yangi', ['240119']);
      await settle();

      expect(container.read(myTeamProvider)?.name, 'Yangi');
      expect(team.captainId, 'u18');
      expect(team.invitedIds, ['u19']);

      await auth().signOut();
      await logIn('240119');
      expect(container.read(myTeamProvider), isNull);

      await teams().acceptInvite(team.id);
      await settle();
      expect(container.read(myTeamProvider)?.memberIds, ['u18', 'u19']);

      await auth().signOut();
      await logIn('240118');
      await teams().leaveTeam(team.id);
      await settle();

      expect(container.read(myTeamProvider), isNull);
      final left = container
          .read(teamsProvider)
          .value!
          .firstWhere((t) => t.id == team.id);
      expect(left.captainId, 'u19');
      expect(left.memberIds, ['u19']);
    });

    test('last member leaving deletes the team', () async {
      await logIn('240118');
      final team = await teams().createTeam('Solo', []);
      await teams().leaveTeam(team.id);
      await settle();
      expect(
        container.read(teamsProvider).value!.map((t) => t.id),
        isNot(contains(team.id)),
      );
    });

    test('invite and decline', () async {
      await logIn('240101');
      await teams().invite('t1', '240120');
      await settle();
      expect(container.read(myTeamProvider)?.invitedIds, contains('u20'));

      await auth().signOut();
      await logIn('240120');
      await teams().declineInvite('t1');
      await settle();
      final t1 = container
          .read(teamsProvider)
          .value!
          .firstWhere((t) => t.id == 't1');
      expect(t1.invitedIds, isNot(contains('u20')));
    });

    test('unknown student ID', () async {
      await logIn('240101');
      expect(
        teams().invite('t1', '999999'),
        throwsMessage('No student with ID 999999'),
      );
    });

    test('removeMember clears their team', () async {
      await logIn('240101');
      await teams().removeMember('t1', 'u04');
      await settle();
      final u04 = await container.read(authRepositoryProvider).getUser('u04');
      expect(u04?.teamId, isNull);
      expect(container.read(myTeamProvider)?.memberIds, isNot(contains('u04')));
    });
  });

  group('games', () {
    test('register the current team', () async {
      await logIn('240112'); // NUU Owls, not in g1 yet
      await games().register('g1');
      await settle();
      expect(game('g1').registeredTeamIds, contains('t4'));
    });

    test('register without a team', () async {
      await logIn('240118');
      expect(
        games().register('g1'),
        throwsMessage('Create or join a team first'),
      );
    });

    test('start, set round, end', () async {
      await games().startGame('g1');
      await settle();
      expect(game('g1').status, GameStatus.live);
      expect(game('g1').currentRound, 1);

      await games().setRound('g1', 3);
      await settle();
      expect(game('g1').currentRound, 3);
      expect(
        games().setRound('g1', 4),
        throwsMessage('This game has 3 rounds'),
      );

      await games().endGame('g1');
      await settle();
      expect(game('g1').status, GameStatus.finished);
    });

    test('updateScore with delta and value, then undo', () async {
      await settle();
      expect(game('g3').totalFor('t1'), 6);
      expect(games().canUndo('g3'), isFalse);

      await games().updateScore('g3', 't1', 2, delta: 3);
      await games().updateScore('g3', 't1', 3, value: 4);
      await settle();
      expect(game('g3').scores['t1'], [4, 5, 4]);
      expect(games().canUndo('g3'), isTrue);

      await games().undo('g3');
      await settle();
      expect(game('g3').scores['t1'], [4, 5, 0]);

      await games().undo('g3');
      await settle();
      expect(game('g3').totalFor('t1'), 6);
      expect(games().canUndo('g3'), isFalse);
    });

    test('scores stop at zero', () async {
      await games().updateScore('g3', 't4', 2, delta: -5);
      await settle();
      expect(game('g3').scores['t4'], [4, 0]);
      expect(games().canUndo('g3'), isFalse, reason: 'nothing changed');
    });

    test('ending a game clears its undo history', () async {
      await games().updateScore('g3', 't1', 2, delta: 1);
      expect(games().canUndo('g3'), isTrue);
      await games().endGame('g3');
      expect(games().canUndo('g3'), isFalse);
    });
  });

  test('leaderboard sorts by total, ties by name and share a place', () async {
    await settle();
    final board = container.read(leaderboardProvider('g3'));

    expect(board.map((e) => e.teamName), [
      'Quiz Wizards',
      'Bilimdonlar',
      'Chaqmoq',
      'NUU Owls',
      'Mantiq',
    ]);
    expect(board.map((e) => e.total), [8, 6, 4, 4, 3]);
    expect(board.map((e) => e.rank), [1, 2, 3, 3, 5]);
    expect(container.read(leaderboardProvider('nope')), isEmpty);
  });

  group('questions', () {
    Future<List<Question>> questions() async {
      final sub = container.listen(questionsProvider, (_, _) {});
      await settle();
      final list = container.read(questionsProvider).value!;
      sub.close();
      return list;
    }

    test('students only see finished games', () async {
      await logIn('240101');
      final list = await questions();
      expect(list, hasLength(20));
      expect(list.map((q) => q.gameId).toSet(), {'g4', 'g5'});
    });

    test('coordinators see everything and can add / delete', () async {
      await logIn('100001');
      expect(await questions(), hasLength(30));

      final notifier = container.read(questionsProvider.notifier);
      final q = await notifier.addQuestion(
        const Question(
          id: '',
          gameId: 'g1',
          round: 3,
          text: 'New?',
          answer: 'Yes',
        ),
      );
      expect(await questions(), hasLength(31));

      await notifier.deleteQuestion(q.id);
      expect(await questions(), hasLength(30));
    });
  });
}
