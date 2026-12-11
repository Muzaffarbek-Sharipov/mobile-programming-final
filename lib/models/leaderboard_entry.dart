/// One row of a game's leaderboard. Built by `leaderboardProvider`,
/// never stored.
class LeaderboardEntry {
  final String teamId;
  final String teamName;
  final List<int> rounds; // points per round, index 0 is round 1
  final int total;

  /// 1-based. Teams with the same total share a place: 1, 2, 2, 4.
  final int rank;

  const LeaderboardEntry({
    required this.teamId,
    required this.teamName,
    required this.rounds,
    required this.total,
    required this.rank,
  });

  @override
  String toString() => '$rank. $teamName $total';
}
