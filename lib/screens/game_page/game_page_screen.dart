import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';
import 'leaderboard_row.dart';

/// Game Page (route `/game`): live or final leaderboard of one game.
///
/// Laid out after the wireframes "S5 · Live game" and "S6 · Final results",
/// with the same greyscale monospace look as the coordinator screens
/// ([WfTheme]).
/// Header (#12) and leaderboard rows (#21), filled with hard-coded sample
/// data. The sample data is swapped for `gamesProvider` /
/// `leaderboardProvider(gameId)` later.
class GamePageScreen extends StatelessWidget {
  const GamePageScreen({super.key, required this.gameId});

  final String gameId;

  // Hard-coded for now.
  static const _sampleTitle = 'NUU Autumn Cup';
  static const _sampleStatus = GameStatus.live;
  static const _sampleCurrentRound = 3;
  static const _sampleRoundCount = 6;

  @override
  Widget build(BuildContext context) {
    const status = _sampleStatus;
    return WfTheme(
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 72,
          // Chevron back button, as in the wireframes.
          leading: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(Icons.chevron_left, size: 32),
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                )
              : null,
          titleSpacing: 0,
          title: const _GamePageTitle(title: _sampleTitle, status: status),
          actions: const [
            _StatusChip(status: status),
            SizedBox(width: 16),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
        ),
        body: Column(
          children: [
            const _RoundBanner(
              status: status,
              currentRound: _sampleCurrentRound,
              roundCount: _sampleRoundCount,
            ),
            const LeaderboardHeader(roundCount: _sampleRoundCount),
            Expanded(
              child: ListView.builder(
                itemCount: _sampleLeaderboard.length,
                itemBuilder: (context, i) {
                  final entry = _sampleLeaderboard[i];
                  return LeaderboardRow(
                    key: ValueKey(entry.teamId),
                    entry: entry,
                    roundCount: _sampleRoundCount,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 10 teams after round 3 of 6, already sorted, ties share a place.
  // Same shape as `leaderboardProvider(gameId)` returns.
  static const _sampleLeaderboard = [
    LeaderboardEntry(
      teamId: 't1',
      teamName: 'Bilimdonlar',
      rounds: [6, 5, 4],
      total: 15,
      rank: 1,
    ),
    LeaderboardEntry(
      teamId: 't2',
      teamName: 'Quiz Wizards',
      rounds: [5, 5, 4],
      total: 14,
      rank: 2,
    ),
    LeaderboardEntry(
      teamId: 't3',
      teamName: 'Chaqmoq',
      rounds: [5, 4, 4],
      total: 13,
      rank: 3,
    ),
    LeaderboardEntry(
      teamId: 't4',
      teamName: 'NUU Owls',
      rounds: [4, 4, 5],
      total: 13,
      rank: 3,
    ),
    LeaderboardEntry(
      teamId: 't5',
      teamName: 'Mantiq',
      rounds: [4, 3, 4],
      total: 11,
      rank: 5,
    ),
    LeaderboardEntry(
      teamId: 't6',
      teamName: 'Sharq Yulduzlari',
      rounds: [3, 4, 3],
      total: 10,
      rank: 6,
    ),
    LeaderboardEntry(
      teamId: 't7',
      teamName: 'Algoritm',
      rounds: [3, 3, 3],
      total: 9,
      rank: 7,
    ),
    LeaderboardEntry(
      teamId: 't8',
      teamName: 'Fizmat Brains',
      rounds: [2, 3, 3],
      total: 8,
      rank: 8,
    ),
    LeaderboardEntry(
      teamId: 't9',
      teamName: 'Zakovatchilar',
      rounds: [2, 2, 2],
      total: 6,
      rank: 9,
    ),
    LeaderboardEntry(
      teamId: 't10',
      teamName: 'Ikkinchi Kurs',
      rounds: [1, 2, 1],
      total: 4,
      rank: 10,
    ),
  ];
}

/// Small overline ("Game Page" / "Final results") above the game title,
/// as in the S5 and S6 wireframes.
class _GamePageTitle extends StatelessWidget {
  const _GamePageTitle({required this.title, required this.status});

  final String title;
  final GameStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overline = status == GameStatus.finished
        ? 'Final results'
        : 'Game Page';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          overline,
          style: theme.textTheme.labelLarge?.copyWith(color: Wf.muted),
        ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Grey strip under the app bar with the round progress. While the game is
/// live it also shows the "updates instantly" dot from the S5 wireframe.
class _RoundBanner extends StatelessWidget {
  const _RoundBanner({
    required this.status,
    required this.currentRound,
    required this.roundCount,
  });

  final GameStatus status;
  final int currentRound;
  final int roundCount;

  String get _roundText => switch (status) {
    GameStatus.upcoming => '$roundCount rounds',
    GameStatus.live => 'Round $currentRound of $roundCount',
    GameStatus.finished => 'Final results · $roundCount rounds',
  };

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Wf.muted);
    final isLive = status == GameStatus.live;
    return Container(
      color: Wf.fill,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (isLive) ...[
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Wf.ink,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Updates instantly as scores are entered',
                style: muted,
              ),
            ),
            const SizedBox(width: 12),
          ] else
            const Spacer(),
          Text(_roundText, style: muted),
        ],
      ),
    );
  }
}

/// Status label in the app bar: dark LIVE, grey UPCOMING / FINISHED,
/// as in the S5 and S6 wireframes.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final GameStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    GameStatus.upcoming => const WfBadge('Upcoming'),
    GameStatus.live => const WfBadge('Live', dark: true),
    GameStatus.finished => const WfBadge('Finished'),
  };
}
