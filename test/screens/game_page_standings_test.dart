import 'package:flutter_test/flutter_test.dart';

import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/screens/game_page/standings.dart';

LeaderboardEntry _entry(
  String id,
  int total,
  int rank, [
  List<int> rounds = const [],
]) => LeaderboardEntry(
  teamId: id,
  teamName: 'Team $id',
  rounds: rounds,
  total: total,
  rank: rank,
);

void main() {
  test('ordinal', () {
    expect([1, 2, 3, 4, 10, 11, 12, 13, 21, 22, 23, 101, 111].map(ordinal), [
      '1st',
      '2nd',
      '3rd',
      '4th',
      '10th',
      '11th',
      '12th',
      '13th',
      '21st',
      '22nd',
      '23rd',
      '101st',
      '111th',
    ]);
  });

  group('roundLeaderboard', () {
    final overall = [
      _entry('a', 11, 1, [6, 5]),
      _entry('b', 10, 2, [4, 6]),
      _entry('c', 9, 3, [5, 4]),
      _entry('d', 4, 4, [4]),
    ];

    test('ranks by the points of that round, ties share a place', () {
      final r1 = roundLeaderboard(overall, 1);
      expect(r1.map((e) => e.teamId), ['a', 'c', 'b', 'd']);
      expect(r1.map((e) => e.total), [6, 5, 4, 4]);
      expect(r1.map((e) => e.rank), [1, 2, 3, 3]);
      expect(r1.every((e) => e.rounds.isEmpty), isTrue);
    });

    test('a team with no score for the round counts 0', () {
      final r2 = roundLeaderboard(overall, 2);
      expect(r2.map((e) => e.teamId), ['b', 'a', 'c', 'd']);
      expect(r2.last.total, 0);
      expect(r2.last.rank, 4);
    });
  });

  group('myStanding', () {
    test('behind the next place', () {
      final board = [_entry('a', 11, 1), _entry('b', 10, 2), _entry('c', 9, 3)];
      final s = myStanding(board, 'c')!;
      expect(s.entry.teamId, 'c');
      expect(s.title, 'Your team is 3rd');
      expect(s.detail, '1 point behind 2nd place');
    });

    test('a tie above counts from the shared place', () {
      final board = [
        _entry('a', 11, 1),
        _entry('b', 8, 2),
        _entry('c', 8, 2),
        _entry('d', 5, 4),
      ];
      final s = myStanding(board, 'd')!;
      expect(s.title, 'Your team is 4th');
      expect(s.detail, '3 points behind 2nd place');
    });

    test('in the lead', () {
      final board = [_entry('a', 11, 1), _entry('b', 9, 2)];
      expect(myStanding(board, 'a')!.detail, '2 points ahead of 2nd place');
    });

    test('tied for the lead', () {
      final board = [_entry('a', 9, 1), _entry('b', 9, 1), _entry('c', 2, 3)];
      final s = myStanding(board, 'b')!;
      expect(s.title, 'Your team is 1st');
      expect(s.detail, 'Tied for 1st place');
    });

    test('the only team has no detail', () {
      expect(myStanding([_entry('a', 0, 1)], 'a')!.detail, isNull);
    });

    test('null when the team is not playing or nobody is signed in', () {
      final board = [_entry('a', 11, 1)];
      expect(myStanding(board, 'x'), isNull);
      expect(myStanding(board, null), isNull);
    });
  });

  group('rankChanges', () {
    // Round 1 totals: a 6, b 4, c 5, d 4  →  places a 1, c 2, b 3, d 3.
    // Now (round 2):  b 10, a 9, c 7, d 4 → places b 1, a 2, c 3, d 4.
    final board = [
      _entry('b', 10, 1, [4, 6]),
      _entry('a', 9, 2, [6, 3]),
      _entry('c', 7, 3, [5, 2]),
      _entry('d', 4, 4, [4]),
    ];

    test('places moved since the previous round', () {
      expect(rankChanges(board, 2), {'b': 2, 'a': -1, 'c': -1, 'd': -1});
    });

    test('nothing to compare with in round 1', () {
      expect(rankChanges(board, 1), isEmpty);
      expect(rankChanges(board, 0), isEmpty);
    });

    test('only rounds before the current one count', () {
      // In round 3 the "before" totals are rounds 1 + 2 = the totals now.
      expect(rankChanges(board, 3).values.every((c) => c == 0), isTrue);
    });
  });
}
