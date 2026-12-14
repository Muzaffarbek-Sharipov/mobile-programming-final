import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';
import 'final_results.dart';
import 'leaderboard_row.dart';

/// Game Page (route `/game`): live or final leaderboard of one game.
///
/// Laid out after the wireframes "S5 · Live game" and "S6 · Final results",
/// with the same greyscale monospace look as the coordinator screens
/// ([WfTheme]).
/// Header (#12), leaderboard rows (#21) and the finished state (#40):
/// a podium with medals for the top 3, the other teams below and a
/// "Practise these questions" button.
/// Filled with hard-coded sample data: the game `g4` is finished, any other
/// id shows the live sample. The sample data is swapped for `gamesProvider`
/// / `leaderboardProvider(gameId)` later.
class GamePageScreen extends StatelessWidget {
  const GamePageScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    final game = gameId == _finishedSample.id ? _finishedSample : _liveSample;
    final status = game.status;
    final finished = status == GameStatus.finished;
    final canPop = Navigator.canPop(context);
    return WfTheme(
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 72,
          // Chevron back button, as in the wireframes.
          leading: canPop
              ? IconButton(
                  icon: const Icon(Icons.chevron_left, size: 32),
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                )
              : null,
          // Next to the back button; 16 from the edge without one.
          titleSpacing: canPop ? 0 : 16,
          title: _GamePageTitle(title: game.title, status: status),
          actions: [
            _StatusChip(status: status),
            const SizedBox(width: 16),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
        ),
        body: finished
            ? _FinalResults(
                leaderboard: game.leaderboard,
                roundCount: game.roundCount,
              )
            : _LiveLeaderboard(
                leaderboard: game.leaderboard,
                status: status,
                currentRound: game.currentRound,
                roundCount: game.roundCount,
              ),
        bottomNavigationBar: finished
            ? WfBottomBar(
                child: WfButton(
                  'Practise these questions',
                  primary: true,
                  onPressed: () => showComingSoon(context, 'Practice'),
                ),
              )
            : null,
      ),
    );
  }

  // Hard-coded for now.
  static const _liveSample = (
    id: 'g1',
    title: 'NUU Autumn Cup',
    status: GameStatus.live,
    currentRound: 3,
    roundCount: 6,
    leaderboard: _sampleLeaderboard,
  );

  static const _finishedSample = (
    id: 'g4',
    title: 'Weekly Zakovat #6',
    status: GameStatus.finished,
    currentRound: 6,
    roundCount: 6,
    leaderboard: _sampleFinalLeaderboard,
  );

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

  // The same 10 teams after all 6 rounds. Two teams share 3rd place.
  static const _sampleFinalLeaderboard = [
    LeaderboardEntry(
      teamId: 't2',
      teamName: 'Quiz Wizards',
      rounds: [5, 5, 4, 6, 5, 6],
      total: 31,
      rank: 1,
    ),
    LeaderboardEntry(
      teamId: 't1',
      teamName: 'Bilimdonlar',
      rounds: [6, 5, 4, 5, 4, 5],
      total: 29,
      rank: 2,
    ),
    LeaderboardEntry(
      teamId: 't4',
      teamName: 'NUU Owls',
      rounds: [4, 4, 5, 5, 4, 5],
      total: 27,
      rank: 3,
    ),
    LeaderboardEntry(
      teamId: 't3',
      teamName: 'Chaqmoq',
      rounds: [5, 4, 4, 4, 5, 5],
      total: 27,
      rank: 3,
    ),
    LeaderboardEntry(
      teamId: 't5',
      teamName: 'Mantiq',
      rounds: [4, 3, 4, 4, 4, 4],
      total: 23,
      rank: 5,
    ),
    LeaderboardEntry(
      teamId: 't6',
      teamName: 'Sharq Yulduzlari',
      rounds: [3, 4, 3, 4, 3, 4],
      total: 21,
      rank: 6,
    ),
    LeaderboardEntry(
      teamId: 't7',
      teamName: 'Algoritm',
      rounds: [3, 3, 3, 3, 4, 3],
      total: 19,
      rank: 7,
    ),
    LeaderboardEntry(
      teamId: 't8',
      teamName: 'Fizmat Brains',
      rounds: [2, 3, 3, 3, 3, 3],
      total: 17,
      rank: 8,
    ),
    LeaderboardEntry(
      teamId: 't9',
      teamName: 'Zakovatchilar',
      rounds: [2, 2, 2, 3, 2, 3],
      total: 14,
      rank: 9,
    ),
    LeaderboardEntry(
      teamId: 't10',
      teamName: 'Ikkinchi Kurs',
      rounds: [1, 2, 1, 2, 2, 2],
      total: 10,
      rank: 10,
    ),
  ];
}

/// Live (or upcoming) game: round banner, header and one row per team.
class _LiveLeaderboard extends StatelessWidget {
  const _LiveLeaderboard({
    required this.leaderboard,
    required this.status,
    required this.currentRound,
    required this.roundCount,
  });

  final List<LeaderboardEntry> leaderboard;
  final GameStatus status;
  final int currentRound;
  final int roundCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RoundBanner(
          status: status,
          currentRound: currentRound,
          roundCount: roundCount,
        ),
        LeaderboardHeader(roundCount: roundCount),
        Expanded(
          child: ListView.builder(
            itemCount: leaderboard.length,
            itemBuilder: (context, i) {
              final entry = leaderboard[i];
              return LeaderboardRow(
                key: ValueKey(entry.teamId),
                entry: entry,
                roundCount: roundCount,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Finished game (wireframe S6): podium with medals for the top 3, the
/// rest of the teams below with their round scores, and a note that the
/// questions are now in Past Questions.
class _FinalResults extends StatelessWidget {
  const _FinalResults({required this.leaderboard, required this.roundCount});

  final List<LeaderboardEntry> leaderboard;
  final int roundCount;

  @override
  Widget build(BuildContext context) {
    final rest = leaderboard.skip(3).toList();
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FinalPodium(leaderboard: leaderboard),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 16),
          LeaderboardHeader(roundCount: roundCount),
          for (final entry in rest)
            LeaderboardRow(
              key: ValueKey(entry.teamId),
              entry: entry,
              roundCount: roundCount,
              showMedal: true,
            ),
        ],
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: WfNote(
            'Questions and answers from this game are now in Past Questions.',
            icon: Icons.menu_book_outlined,
          ),
        ),
      ],
    );
  }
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
