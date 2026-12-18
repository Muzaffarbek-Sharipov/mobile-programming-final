import '../../models/models.dart';

/// "1st", "2nd", "3rd", "4th", "11th", "21st" …
String ordinal(int n) {
  final lastTwo = n % 100;
  if (lastTwo >= 11 && lastTwo <= 13) return '${n}th';
  return switch (n % 10) {
    1 => '${n}st',
    2 => '${n}nd',
    3 => '${n}rd',
    _ => '${n}th',
  };
}

/// Leaderboard of one [round] (1-based), built from the overall one: each
/// team's points in that round as its total, highest first, ties by team
/// name. A team with no score for the round counts 0. Teams with the same
/// points share a place, as on the overall leaderboard.
///
/// The entries have no `rounds`, so a [LeaderboardRow] with `roundCount: 0`
/// shows only the place, the team and the points.
List<LeaderboardEntry> roundLeaderboard(
  List<LeaderboardEntry> overall,
  int round,
) {
  int pointsOf(LeaderboardEntry e) =>
      round >= 1 && round <= e.rounds.length ? e.rounds[round - 1] : 0;

  final rows = [for (final e in overall) (entry: e, points: pointsOf(e))]
    ..sort((a, b) {
      final byPoints = b.points.compareTo(a.points);
      return byPoints != 0
          ? byPoints
          : a.entry.teamName.compareTo(b.entry.teamName);
    });

  return [
    for (final row in rows)
      LeaderboardEntry(
        teamId: row.entry.teamId,
        teamName: row.entry.teamName,
        rounds: const [],
        total: row.points,
        rank: rows.indexWhere((r) => r.points == row.points) + 1,
      ),
  ];
}

/// Where the user's team stands, for the bar under the live leaderboard
/// (wireframe S5): "Your team is 3rd" and how far it is from the next
/// place, e.g. "1 point behind 2nd place". Null when [myTeamId] is not on
/// [leaderboard].
({LeaderboardEntry entry, String title, String? detail})? myStanding(
  List<LeaderboardEntry> leaderboard,
  String? myTeamId,
) {
  final mine = leaderboard.where((e) => e.teamId == myTeamId).firstOrNull;
  if (mine == null) return null;

  String points(int n) => n == 1 ? '1 point' : '$n points';

  // The leaderboard is sorted, so the last team above is the closest one.
  final above = leaderboard.where((e) => e.total > mine.total).lastOrNull;
  final below = leaderboard.where((e) => e.total < mine.total).firstOrNull;
  final tied = leaderboard.any(
    (e) => e.teamId != mine.teamId && e.total == mine.total,
  );

  final String? detail;
  if (above != null) {
    detail =
        '${points(above.total - mine.total)} behind '
        '${ordinal(above.rank)} place';
  } else if (tied) {
    detail = 'Tied for 1st place';
  } else if (below != null) {
    detail =
        '${points(mine.total - below.total)} ahead of '
        '${ordinal(below.rank)} place';
  } else {
    detail = null;
  }

  return (
    entry: mine,
    title: 'Your team is ${ordinal(mine.rank)}',
    detail: detail,
  );
}

/// How many places each team moved since the end of the previous round:
/// `+1` is one place up, `-2` two places down, `0` no change. Keyed by team
/// id.
///
/// The places before are the ranks by the totals of rounds
/// 1 … [currentRound] − 1 (ties share a place, as on the leaderboard). In
/// round 1 there is nothing to compare with, so the map is empty.
Map<String, int> rankChanges(
  List<LeaderboardEntry> leaderboard,
  int currentRound,
) {
  if (currentRound < 2) return const {};
  final played = currentRound - 1;
  int before(LeaderboardEntry e) =>
      e.rounds.take(played).fold(0, (sum, points) => sum + points);

  final totals = {for (final e in leaderboard) e.teamId: before(e)};
  return {
    for (final e in leaderboard)
      e.teamId:
          (1 + totals.values.where((t) => t > totals[e.teamId]!).length) -
          e.rank,
  };
}
