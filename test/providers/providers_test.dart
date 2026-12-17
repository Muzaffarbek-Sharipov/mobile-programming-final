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

    test('last member leaving cancels upcoming registrations', () async {
      await logIn('240118');
      final team = await teams().createTeam('Solo', []);
      await settle();
      await games().register('g1');
      await settle();
      expect(game('g1').registeredTeamIds, contains(team.id));

      await teams().leaveTeam(team.id);
      await settle();
      expect(game('g1').registeredTeamIds, isNot(contains(team.id)));
    });

    test("last player can't leave during a live game", () async {
      await logIn('240115'); // Mantiq captain, Mantiq plays the live g3
      await teams().removeMember('t5', 'u16');
      await settle();

      expect(
        teams().leaveTeam('t5'),
        throwsMessage(
          'Your team is in a live game. You can leave after it ends.',
        ),
      );
    });

    test('a team that already played is kept for past results', () async {
      await logIn('100001');
      await games().endGame('g3');
      await auth().signOut();
      await logIn('240115');
      await teams().removeMember('t5', 'u16');
      await teams().leaveTeam('t5');
      await settle();

      final mantiq = container
          .read(teamsProvider)
          .value!
          .firstWhere((t) => t.id == 't5');
      expect(mantiq.memberIds, isEmpty);
      expect(mantiq.name, 'Mantiq');
      expect(game('g5').registeredTeamIds, contains('t5'));
      expect(container.read(myTeamProvider), isNull);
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
      await logIn('240112'); // NUU Owls captain, not in g1 yet
      await games().register('g1');
      await settle();
      expect(game('g1').registeredTeamIds, contains('t4'));
    });

    test('start, set round, end', () async {
      await logIn('100001');
      await games().endGame('g3'); // only one game can be live
      await settle();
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
      await logIn('100001');
      await games().setRound('g3', 3);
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
      await logIn('100001');
      await games().updateScore('g3', 't4', 2, delta: -5);
      await settle();
      expect(game('g3').scores['t4'], [4, 0]);
      expect(games().canUndo('g3'), isFalse, reason: 'nothing changed');
    });

    test('ending a game clears its undo history', () async {
      await logIn('100001');
      await games().updateScore('g3', 't1', 2, delta: 1);
      expect(games().canUndo('g3'), isTrue);
      await games().endGame('g3');
      expect(games().canUndo('g3'), isFalse);
    });

    test('create and edit go through the same checks', () async {
      await logIn('100001');
      final start = DateTime.now().add(const Duration(days: 3));
      final draft = Game(
        id: '',
        title: 'Winter Cup',
        place: 'Room 101',
        startTime: start,
        regDeadline: start.subtract(const Duration(days: 1)),
        teamLimit: 8,
        roundCount: 3,
      );

      final created = await games().createGame(draft);
      await settle();
      expect(game(created.id).status, GameStatus.upcoming);

      expect(
        games().createGame(draft.copyWith(teamLimit: 1)),
        throwsMessage('Team limit must be between 2 and 50'),
      );
      expect(
        games().createGame(draft.copyWith(roundCount: 11)),
        throwsMessage('Rounds must be between 1 and 10'),
      );
      expect(
        games().createGame(draft.copyWith(regDeadline: start)),
        throwsMessage('The deadline must be before the start'),
      );
      expect(
        games().createGame(
          draft.copyWith(startTime: DateTime.now().subtract(Duration.zero)),
        ),
        throwsMessage('The start must be in the future'),
      );

      // the form can't wipe registrations, and the limit can't go below them
      await games().updateGame(
        game('g1').copyWith(title: 'Renamed', registeredTeamIds: const []),
      );
      await settle();
      expect(game('g1').title, 'Renamed');
      expect(game('g1').registeredTeamIds, hasLength(3));
      expect(
        games().updateGame(game('g1').copyWith(teamLimit: 2)),
        throwsMessage(
          "3 teams are already registered, the limit can't be lower",
        ),
      );
    });
  });

  group('register rules', () {
    test('only the captain registers', () async {
      await logIn('240102'); // in Bilimdonlar, not captain
      expect(
        games().register('g1'),
        throwsMessage('Only the team captain can register the team'),
      );
    });

    test('no team, coordinator', () async {
      await logIn('240118');
      expect(
        games().register('g1'),
        throwsMessage('Create or join a team first'),
      );
      await auth().signOut();
      await logIn('100001');
      expect(games().register('g1'), throwsMessage("Coordinators don't play"));
    });

    test('already registered, full, started', () async {
      await logIn('240101'); // Bilimdonlar is in g1 and g2
      expect(
        games().register('g1'),
        throwsMessage('Your team is already registered'),
      );

      await auth().signOut();
      await logIn('240115'); // Mantiq captain
      expect(games().register('g2'), throwsMessage('Sorry, this game is full'));

      await auth().signOut();
      await logIn('240118');
      await teams().createTeam('Late Team', []);
      expect(
        games().register('g3'),
        throwsMessage('This game has already started'),
      );
    });

    test('deadline passed', () async {
      final store = container.read(mockStoreProvider);
      store.games['g1'] = store.games['g1']!.copyWith(
        regDeadline: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      await logIn('240112');
      expect(
        games().register('g1'),
        throwsMessage('The registration deadline has passed'),
      );
    });
  });

  group('game control rules', () {
    test('students can not manage games', () async {
      await logIn('240101');
      for (final call in [
        () => games().startGame('g1'),
        () => games().endGame('g3'),
        () => games().updateScore('g3', 't1', 1, delta: 1),
        () => games().deleteGame('g4'),
      ]) {
        expect(call(), throwsMessage('Only coordinators can do this'));
      }
    });

    test('one live game at a time, needs teams', () async {
      await logIn('100001');
      expect(
        games().startGame('g1'),
        throwsMessage('"NUU Zakovat Cup: Autumn Final" is still live'),
      );

      await games().endGame('g3');
      final store = container.read(mockStoreProvider);
      store.games['g1'] = store.games['g1']!.copyWith(
        registeredTeamIds: const [],
      );
      expect(
        games().startGame('g1'),
        throwsMessage('No teams are registered yet'),
      );
    });

    test('scoring only in started rounds of a live game', () async {
      await logIn('100001');
      expect(
        games().updateScore('g3', 't1', 3, delta: 1),
        throwsMessage("Round 3 hasn't started yet"),
      );
      expect(
        games().updateScore('g4', 't1', 1, delta: 1),
        throwsMessage('This game is not live'),
      );
      expect(
        games().deleteGame('g3'),
        throwsMessage('End the game before deleting it'),
      );
    });
  });

  group('team rules', () {
    test('one team per student', () async {
      await logIn('240101');
      expect(
        teams().createTeam('Second', []),
        throwsMessage('You are already in a team'),
      );
      await auth().signOut();
      await logIn('240115');
      expect(
        teams().invite('t5', '240101'),
        throwsMessage('Aziza Karimova is already in a team'),
      );
    });

    test('only the captain invites and removes', () async {
      await logIn('240102');
      expect(
        teams().invite('t1', '240118'),
        throwsMessage('Only the captain can do this'),
      );
      expect(
        teams().removeMember('t1', 'u03'),
        throwsMessage('Only the captain can do this'),
      );

      await auth().signOut();
      await logIn('240101');
      expect(
        teams().removeMember('t1', 'u01'),
        throwsMessage("You can't remove yourself, use Leave team"),
      );
    });

    test(
      'pending invites count towards the limit, captain can cancel',
      () async {
        await logIn('240101'); // Bilimdonlar has 4 players
        await teams().invite('t1', '240118');
        await teams().invite('t1', '240119');
        expect(
          teams().invite('t1', '240120'),
          throwsMessage('The team is full (6 players with invites)'),
        );

        await teams().cancelInvite('t1', 'u19');
        await teams().invite('t1', '240120');
        await settle();
        expect(container.read(myTeamProvider)?.invitedIds, ['u18', 'u20']);
      },
    );

    test('joining a team drops the other invites', () async {
      await logIn('240101');
      await teams().invite('t1', '240117'); // also invited to Mantiq
      await auth().signOut();

      await logIn('240117');
      await teams().acceptInvite('t1');
      await settle();

      final mantiq = container
          .read(teamsProvider)
          .value!
          .firstWhere((t) => t.id == 't5');
      expect(mantiq.invitedIds, isNot(contains('u17')));
      expect(
        teams().acceptInvite('t5'),
        throwsMessage('This invite is no longer valid'),
      );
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

      expect(
        notifier.addQuestion(
          const Question(id: '', gameId: 'g1', round: 4, text: 'X', answer: ''),
        ),
        throwsMessage('This game has 3 rounds'),
      );
    });

    test('students can not change questions', () async {
      await logIn('240101');
      expect(
        container.read(questionsProvider.notifier).deleteQuestion('q01'),
        throwsMessage('Only coordinators can do this'),
      );
    });
  });

  group('review fixes', () {
    ProviderContainer slow() {
      final c = ProviderContainer.test(
        overrides: [
          mockStoreProvider.overrideWithValue(
            MockStore.seeded(latency: const Duration(milliseconds: 20)),
          ),
        ],
      );
      c.listen(gamesProvider, (_, _) {});
      return c;
    }

    test(
      'quick taps are not lost and undo goes back one tap at a time',
      () async {
        final c = slow();
        await c.read(authProvider.notifier).signIn('100001', pw);
        final g = c.read(gamesProvider.notifier);
        final repo = c.read(gameRepositoryProvider);

        // t1 round 2 starts at 2
        await Future.wait([
          g.updateScore('g3', 't1', 2, delta: 1),
          g.updateScore('g3', 't1', 2, delta: 1),
          g.updateScore('g3', 't1', 2, delta: 1),
        ]);
        expect((await repo.getGame('g3'))!.scores['t1'], [4, 5]);

        await g.undo('g3');
        expect((await repo.getGame('g3'))!.scores['t1'], [4, 4]);
        await Future.wait([g.undo('g3'), g.undo('g3')]);
        expect((await repo.getGame('g3'))!.scores['t1'], [4, 2]);
        expect(g.canUndo('g3'), isFalse);
      },
    );

    test('canUndo is already true while the score is being saved', () async {
      final c = slow();
      await c.read(authProvider.notifier).signIn('100001', pw);
      final g = c.read(gamesProvider.notifier);

      final pending = g.updateScore('g3', 't1', 2, delta: 1);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(g.canUndo('g3'), isTrue);
      await pending;
    });

    test('score changes do not reload questions for students', () async {
      await logIn('240101');
      final states = <bool>[];
      container.listen(
        questionsProvider,
        (_, next) => states.add(next.isLoading),
      );
      await settle();
      states.clear();

      await container.read(gameRepositoryProvider).setScore('g3', 't1', 2, 9);
      await settle();
      // the mock store pings every listener, so a plain data event is fine,
      // but it must not go back to loading
      expect(states, isNot(contains(true)));

      // ending a game does change what students see
      await container.read(authProvider.notifier).signOut();
      await logIn('100001');
      await games().endGame('g3');
      await settle();
      expect(container.read(questionsProvider).value, hasLength(30));
    });

    test('an upcoming game can be edited on game day', () async {
      await logIn('100001');
      await settle();
      final g1 = game('g1');
      container.read(mockStoreProvider).games['g1'] = g1.copyWith(
        startTime: DateTime.now().subtract(const Duration(minutes: 5)),
        regDeadline: DateTime.now().subtract(const Duration(hours: 1)),
      );
      final stored = (await container
          .read(gameRepositoryProvider)
          .getGame('g1'))!;

      await games().updateGame(stored.copyWith(place: 'Room 305'));
      await settle();
      expect(game('g1').place, 'Room 305');

      // moving the start into the past is still refused
      expect(
        games().updateGame(
          stored.copyWith(
            startTime: stored.startTime.subtract(const Duration(days: 1)),
          ),
        ),
        throwsMessage('The start must be in the future'),
      );
    });

    test('deadline uses the clock provider', () async {
      final late = ProviderContainer.test(
        overrides: [
          mockStoreProvider.overrideWithValue(
            MockStore.seeded(latency: Duration.zero),
          ),
          clockProvider.overrideWithValue(
            () => DateTime.now().add(const Duration(days: 30)),
          ),
        ],
      );
      await late.read(authProvider.notifier).signIn('240112', pw);
      expect(
        late.read(gamesProvider.notifier).register('g1'),
        throwsMessage('The registration deadline has passed'),
      );
    });
  });
}
