import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';
import 'final_results.dart';
import 'leaderboard_row.dart';
import 'standings.dart';

/// Game Page (route `/game`): live or final leaderboard of one game.
///
/// Laid out after the wireframes "S5 · Live game" and "S6 · Final results",
/// with the same greyscale monospace look as the coordinator screens
/// ([WfTheme]).
///
/// The game comes from `gamesProvider` and the sorted rows from
/// `leaderboardProvider(gameId)`, so scores entered on Game Control show
/// up here right away. The current user's team (`myTeamProvider`) is
/// highlighted with a YOU badge. A live game has Overall / Round 1 / …
/// tabs and a bar at the bottom with the own team's place ("Your team is
/// 3rd · 1 point behind 2nd place") and total. A finished game shows the
/// podium with medals and a "Practise these questions" button that opens
/// Past Questions for this game.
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
    final live = status == GameStatus.live;
    final standing = live ? myStanding(leaderboard, myTeamId) : null;
    final canPop = Navigator.canPop(context);
    final scaffold = Scaffold(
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
        // Live: Overall / Round 1 / Round 2 … tabs (S5 wireframe).
        bottom: live
            ? _RoundTabs(roundCount: game.roundCount)
            : const PreferredSize(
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
              tabs: live,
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
          : standing == null
          ? null
          : _MyStandingBar(
              rank: standing.entry.rank,
              total: standing.entry.total,
              title: standing.title,
              detail: standing.detail,
            ),
    );
    return WfTheme(
      child: live
          ? DefaultTabController(length: game.roundCount + 1, child: scaffold)
          : scaffold,
    );
  }
}

/// "Overall", then one tab per round, under the app bar of a live game.
class _RoundTabs extends StatelessWidget implements PreferredSizeWidget {
  const _RoundTabs({required this.roundCount});

  final int roundCount;

  @override
  Size get preferredSize => const Size.fromHeight(kTextTabBarHeight);

  @override
  Widget build(BuildContext context) {
    return TabBar(
      // Six rounds do not fit on a phone, so the tabs scroll.
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      tabs: [
        const Tab(text: 'Overall'),
        for (var round = 1; round <= roundCount; round++)
          Tab(text: 'Round $round'),
      ],
    );
  }
}

/// Bar under a live leaderboard with the user's own team (S5 wireframe):
/// its place in a grey circle, "Your team is 3rd", how far it is from the
/// next place, and its total.
class _MyStandingBar extends StatelessWidget {
  const _MyStandingBar({
    required this.rank,
    required this.total,
    required this.title,
    this.detail,
  });

  final int rank;
  final int total;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bold = text.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    final detail = this.detail;
    return WfBottomBar(
      key: const ValueKey('my-standing'),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Wf.fill,
              shape: BoxShape.circle,
            ),
            child: Text('$rank', style: bold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bold,
                ),
                if (detail != null)
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: Wf.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$total',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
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

/// Live (or upcoming) game: round banner, then the leaderboard. With
/// [tabs] (live game) the leaderboard sits in a [TabBarView]: the overall
/// one first, then one per round, ranked by that round's points.
class _LiveLeaderboard extends StatelessWidget {
  const _LiveLeaderboard({
    required this.leaderboard,
    required this.status,
    required this.currentRound,
    required this.roundCount,
    required this.myTeamId,
    this.tabs = false,
  });

  final List<LeaderboardEntry> leaderboard;
  final GameStatus status;
  final int currentRound;
  final int roundCount;
  final String? myTeamId;
  final bool tabs;

  @override
  Widget build(BuildContext context) {
    final overall = _Board(
      leaderboard: leaderboard,
      roundCount: roundCount,
      myTeamId: myTeamId,
    );
    return Column(
      children: [
        _RoundBanner(
          status: status,
          currentRound: currentRound,
          roundCount: roundCount,
        ),
        Expanded(
          child: !tabs
              ? overall
              : TabBarView(
                  children: [
                    overall,
                    for (var round = 1; round <= roundCount; round++)
                      round > currentRound
                          ? _RoundNotStarted(round: round)
                          : _Board(
                              leaderboard: roundLeaderboard(leaderboard, round),
                              roundCount: 0,
                              totalLabel: 'POINTS',
                              myTeamId: myTeamId,
                            ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Grey header and one row per team. With `roundCount: 0` only the place,
/// team and [totalLabel] column (a round tab).
class _Board extends StatelessWidget {
  const _Board({
    required this.leaderboard,
    required this.roundCount,
    required this.myTeamId,
    this.totalLabel = 'TOTAL',
  });

  final List<LeaderboardEntry> leaderboard;
  final int roundCount;
  final String? myTeamId;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LeaderboardHeader(roundCount: roundCount, totalLabel: totalLabel),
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

/// Tab of a round the coordinator has not started yet.
class _RoundNotStarted extends StatelessWidget {
  const _RoundNotStarted({required this.round});

  final int round;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Round $round has not started yet',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: Wf.muted),
        ),
      ),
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
