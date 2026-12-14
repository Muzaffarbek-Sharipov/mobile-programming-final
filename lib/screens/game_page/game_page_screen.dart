import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';
import 'final_results.dart';
import 'leaderboard_row.dart';

/// Game Page (route `/game`): live or final leaderboard of one game.
///
/// Laid out after the wireframes "S5 · Live game" and "S6 · Final results",
/// with the same greyscale monospace look as the coordinator screens
/// ([WfTheme]).
///
/// The game comes from `gamesProvider` and the sorted rows from
/// `leaderboardProvider(gameId)`, so scores entered on Game Control show
/// up here right away. The current user's team (`myTeamProvider`) is
/// highlighted with a YOU badge. A finished game shows the podium with
/// medals and a "Practise these questions" button that opens Past
/// Questions for this game.
class GamePageScreen extends ConsumerWidget {
  const GamePageScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);
    final leaderboard = ref.watch(leaderboardProvider(gameId));
    final myTeamId = ref.watch(myTeamProvider)?.id;

    Game? game;
    for (final g in games.value ?? const <Game>[]) {
      if (g.id == gameId) game = g;
    }
    if (game == null) {
      return _NoGame(
        message: games.hasError
            ? 'Could not load the game'
            : games.isLoading
            ? null
            : 'Game not found',
      );
    }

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
                leaderboard: leaderboard,
                roundCount: game.roundCount,
                myTeamId: myTeamId,
              )
            : _LiveLeaderboard(
                leaderboard: leaderboard,
                status: status,
                currentRound: game.currentRound,
                roundCount: game.roundCount,
                myTeamId: myTeamId,
              ),
        bottomNavigationBar: finished
            ? WfBottomBar(
                child: WfButton(
                  'Practise these questions',
                  primary: true,
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.pastQuestions,
                    arguments: gameId,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

/// While the games load: a spinner. With a [message]: the game is missing
/// or failed to load.
class _NoGame extends StatelessWidget {
  const _NoGame({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('Game Page')),
        body: Center(
          child: message == null
              ? const CircularProgressIndicator()
              : Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// Live (or upcoming) game: round banner, header and one row per team.
class _LiveLeaderboard extends StatelessWidget {
  const _LiveLeaderboard({
    required this.leaderboard,
    required this.status,
    required this.currentRound,
    required this.roundCount,
    required this.myTeamId,
  });

  final List<LeaderboardEntry> leaderboard;
  final GameStatus status;
  final int currentRound;
  final int roundCount;
  final String? myTeamId;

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
        if (leaderboard.isEmpty)
          const Expanded(child: Center(child: Text('No teams yet')))
        else
          Expanded(
            child: ListView.builder(
              itemCount: leaderboard.length,
              itemBuilder: (context, i) {
                final entry = leaderboard[i];
                return LeaderboardRow(
                  key: ValueKey(entry.teamId),
                  entry: entry,
                  roundCount: roundCount,
                  isMine: entry.teamId == myTeamId,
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
  const _FinalResults({
    required this.leaderboard,
    required this.roundCount,
    required this.myTeamId,
  });

  final List<LeaderboardEntry> leaderboard;
  final int roundCount;
  final String? myTeamId;

  @override
  Widget build(BuildContext context) {
    final rest = leaderboard.skip(3).toList();
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FinalPodium(leaderboard: leaderboard, myTeamId: myTeamId),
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
              isMine: entry.teamId == myTeamId,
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
