import 'package:flutter_test/flutter_test.dart';
import 'package:zakovat_club/models/models.dart';

void main() {
  final deadline = DateTime(2026, 12, 20, 18);
  final beforeDeadline = DateTime(2026, 12, 19);
  final afterDeadline = DateTime(2026, 12, 21);

  Game makeGame({
    int teamLimit = 3,
    List<String> teams = const [],
    GameStatus status = GameStatus.upcoming,
    Map<String, List<int>> scores = const {},
  }) {
    return Game(
      id: 'g1',
      title: 'Friday game',
      place: 'Room 204',
      startTime: DateTime(2026, 12, 21, 16),
      regDeadline: deadline,
      teamLimit: teamLimit,
      roundCount: 3,
      status: status,
      registeredTeamIds: teams,
      scores: scores,
    );
  }

  group('spotsLeft / isFull', () {
    test('empty game has all spots', () {
      final game = makeGame();
      expect(game.spotsLeft, 3);
      expect(game.isFull, isFalse);
    });

    test('counts registered teams', () {
      expect(makeGame(teams: ['a']).spotsLeft, 2);
    });

    test('full when limit reached', () {
      final game = makeGame(teams: ['a', 'b', 'c']);
      expect(game.spotsLeft, 0);
      expect(game.isFull, isTrue);
    });

    test('never goes below zero if the limit is lowered later', () {
      final game = makeGame(teams: ['a', 'b', 'c']).copyWith(teamLimit: 2);
      expect(game.spotsLeft, 0);
      expect(game.isFull, isTrue);
    });
  });

  group('totalFor', () {
    test('sums all rounds', () {
      final game = makeGame(
        scores: {
          'a': [3, 2, 4],
          'b': [1],
        },
      );
      expect(game.totalFor('a'), 9);
      expect(game.totalFor('b'), 1);
    });

    test('team without scores has 0', () {
      expect(makeGame().totalFor('nobody'), 0);
    });
  });

  group('registration', () {
    test('open before the deadline', () {
      expect(makeGame().registrationOpenAt(beforeDeadline), isTrue);
    });

    test('closed after the deadline', () {
      expect(makeGame().registrationOpenAt(afterDeadline), isFalse);
    });

    test('closed exactly at the deadline', () {
      expect(makeGame().registrationOpenAt(deadline), isFalse);
    });

    test('closed when full', () {
      final game = makeGame(teams: ['a', 'b', 'c']);
      expect(game.registrationOpenAt(beforeDeadline), isFalse);
    });

    test('closed once the game is live or finished', () {
      expect(
        makeGame(status: GameStatus.live).registrationOpenAt(beforeDeadline),
        isFalse,
      );
      expect(
        makeGame(status: GameStatus.finished)
            .registrationOpenAt(beforeDeadline),
        isFalse,
      );
    });

    test('isRegistrationOpen uses the current time', () {
      final future = makeGame().copyWith(
        regDeadline: DateTime.now().add(const Duration(days: 1)),
      );
      final past = makeGame().copyWith(
        regDeadline: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(future.isRegistrationOpen, isTrue);
      expect(past.isRegistrationOpen, isFalse);
    });
  });

  test('copyWith keeps the other fields', () {
    final game = makeGame(teams: ['a']);
    final live = game.copyWith(status: GameStatus.live, currentRound: 1);

    expect(live.status, GameStatus.live);
    expect(live.currentRound, 1);
    expect(live.id, game.id);
    expect(live.title, game.title);
    expect(live.registeredTeamIds, ['a']);
    expect(game.status, GameStatus.upcoming, reason: 'original unchanged');
  });

  test('toMap / fromMap round trip', () {
    final game = makeGame(
      teams: ['a', 'b'],
      status: GameStatus.live,
      scores: {
        'a': [1, 2],
        'b': [0, 3],
      },
    ).copyWith(rules: 'No phones', currentRound: 2);

    final back = Game.fromMap(game.id, game.toMap());

    expect(back.title, game.title);
    expect(back.rules, 'No phones');
    expect(back.startTime, game.startTime);
    expect(back.regDeadline, game.regDeadline);
    expect(back.status, GameStatus.live);
    expect(back.currentRound, 2);
    expect(back.registeredTeamIds, ['a', 'b']);
    expect(back.totalFor('b'), 3);
  });

  test('fromMap reads millis and unknown status safely', () {
    final game = Game.fromMap('g2', {
      'title': 'Old game',
      'startTime': DateTime(2026, 1, 1).millisecondsSinceEpoch,
      'regDeadline': '2025-12-31T12:00:00.000',
      'status': 'something-else',
      'scores': {
        'a': [1.0, 2],
      },
    });

    expect(game.startTime, DateTime(2026, 1, 1));
    expect(game.regDeadline, DateTime(2025, 12, 31, 12));
    expect(game.status, GameStatus.upcoming);
    expect(game.totalFor('a'), 3);
  });
}
