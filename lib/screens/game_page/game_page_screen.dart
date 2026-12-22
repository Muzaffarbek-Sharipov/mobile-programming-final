import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/state_views.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import 'final_results.dart';
import 'leaderboard_row.dart';
import 'standings.dart';

/// Game Page (route `/game`): live or final leaderboard of one game, after
/// the wireframes "S5 · Live game" and "S6 · Final results".
///
/// The game comes from `gamesProvider` and the sorted rows from
/// `leaderboardProvider(gameId)`, so scores entered on Game Control show
/// up here right away. The game itself (status, title, rounds) is the hero
/// card under the app bar. The current user's team (`myTeamProvider`) is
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

    final game = games.value?.where((g) => g.id == gameId).lastOrNull;
    if (game == null) {
      return _NoGame(
        message: games.hasError
            ? 'Could not load the game'
            : games.isLoading
            ? null
            : 'Game not found',
        failed: games.hasError,
      );
    }

    final status = game.status;
    final finished = status == GameStatus.finished;
    final live = status == GameStatus.live;
    final standing = live ? myStanding(leaderboard, myTeamId) : null;
    return WfTheme(
      child: Builder(
        // inside WfTheme, so the hero is measured with the app's text styles
        builder: (context) {
          final scaffold = Scaffold(
            appBar: AppBar(
              title: Text(finished ? 'Final results' : 'Game Page'),
              bottom: _appBarBottom(context, game, tabs: live),
            ),
            body: finished
                ? _FinalResults(
                    leaderboard: leaderboard,
                    roundCount: game.roundCount,
                    myTeamId: myTeamId,
                  )
                : _LiveLeaderboard(
                    leaderboard: leaderboard,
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
          return live
              ? DefaultTabController(
                  length: game.roundCount + 1,
                  child: scaffold,
                )
              : scaffold;
        },
      ),
    );
  }

  /// The hero card, and for a live game the Overall / Round 1 / … tabs
  /// under it.
  static PreferredSizeWidget _appBarBottom(
    BuildContext context,
    Game game, {
    required bool tabs,
  }) {
    final hero = _GameHero.sized(context, game: game);
    if (!tabs) return hero;
    final tabBar = TabBar(
      // six rounds don't fit on a phone, so the tabs scroll
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      onTap: (_) => Wf.tick(),
      tabs: [
        const Tab(text: 'Overall'),
        for (var round = 1; round <= game.roundCount; round++)
          Tab(text: 'Round $round'),
      ],
    );
    return PreferredSize(
      preferredSize: Size.fromHeight(
        hero.preferredSize.height + tabBar.preferredSize.height,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [hero, tabBar]),
    );
  }
}

/// While the games load: a spinner. With a [message]: the game is missing
/// or failed to load.
class _NoGame extends StatelessWidget {
  const _NoGame({this.message, this.failed = false});

  final String? message;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('Game Page')),
        body: message == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : EmptyState(
                icon: Icons.search_rounded,
                art: failed ? WfArtwork.offline : WfArtwork.games,
                message: message,
              ),
      ),
    );
  }
}

/// The game's hero card: status badge and round, title, and a strip with
/// one segment per round. It sits in the app bar's `bottom`, which needs a
/// fixed height, so [sized] measures the text first.
class _GameHero extends StatelessWidget {
  const _GameHero({required this.game});

  final Game game;

  static const _margin = EdgeInsets.fromLTRB(Wf.s4, Wf.s1, Wf.s4, Wf.s4);
  static const _padding = EdgeInsets.all(Wf.s5);
  static const _track = 6.0;
  static const _note = 'Updates instantly as scores are entered';

  bool get _live => game.status == GameStatus.live;

  String get _roundText => switch (game.status) {
    GameStatus.upcoming ||
    GameStatus.finished => plural(game.roundCount, 'round'),
    GameStatus.live => 'Round ${game.currentRound} of ${game.roundCount}',
  };

  static TextStyle? _titleStyle(TextTheme t) =>
      t.headlineSmall?.copyWith(color: Colors.white);
  static TextStyle? _roundStyle(TextTheme t) =>
      t.labelLarge?.copyWith(color: Colors.white.withValues(alpha: 0.85));
  static TextStyle? _noteStyle(TextTheme t) =>
      t.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.75));
  static TextStyle? _badgeStyle(TextTheme t) =>
      t.labelMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.5);

  /// The hero wrapped in a [PreferredSize] tall enough for its text at the
  /// current width and text scale.
  static PreferredSize sized(BuildContext context, {required Game game}) {
    final hero = _GameHero(game: game);
    final t = Theme.of(context).textTheme;
    final width =
        MediaQuery.sizeOf(context).width -
        _margin.horizontal -
        _padding.horizontal;

    double measure(String text, TextStyle? style, {int maxLines = 1}) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
      )..layout(maxWidth: math.max(0, width));
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final topRow = math.max(
      measure('LIVE', _badgeStyle(t)) + 8, // WfBadge has 4 dp above and below
      measure(hero._roundText, _roundStyle(t)),
    );
    final height =
        _margin.vertical +
        _padding.vertical +
        topRow +
        Wf.s3 +
        measure(game.title, _titleStyle(t), maxLines: 2) +
        (hero._live ? Wf.s1 + measure(_note, _noteStyle(t), maxLines: 2) : 0) +
        (game.roundCount > 0 ? Wf.s4 + _track : 0) +
        2; // rounding slack

    return PreferredSize(
      preferredSize: Size.fromHeight(height),
      child: SizedBox(height: height, child: hero),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: _margin,
      child: WfHero(
        padding: _padding,
        // never throw if the measured height comes out a pixel short
        child: ClipRect(
          child: OverflowBox(
            alignment: AlignmentDirectional.topStart,
            minHeight: 0,
            maxHeight: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    switch (game.status) {
                      GameStatus.upcoming => const WfBadge('Upcoming'),
                      GameStatus.live => const WfBadge('Live'),
                      GameStatus.finished => const WfBadge('Finished'),
                    },
                    const SizedBox(width: Wf.s3),
                    Expanded(
                      child: Text(
                        _roundText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: _roundStyle(t),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Wf.s3),
                Text(
                  game.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _titleStyle(t),
                ),
                if (_live) ...[
                  const SizedBox(height: Wf.s1),
                  Text(
                    _note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _noteStyle(t),
                  ),
                ],
                if (game.roundCount > 0) ...[
                  const SizedBox(height: Wf.s4),
                  _RoundTrack(game: game, height: _track),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One segment per round: played rounds white, the round being played
/// gold, the rest faint. Segments fade to their new colour when the
/// coordinator moves on.
class _RoundTrack extends StatelessWidget {
  const _RoundTrack({required this.game, required this.height});

  final Game game;
  final double height;

  Color _colorFor(int round) {
    final faint = Colors.white.withValues(alpha: 0.2);
    return switch (game.status) {
      GameStatus.upcoming => faint,
      GameStatus.finished => Colors.white.withValues(alpha: 0.85),
      GameStatus.live when round < game.currentRound => Colors.white,
      GameStatus.live when round == game.currentRound => Wf.gold,
      GameStatus.live => faint,
    };
  }

  @override
  Widget build(BuildContext context) {
    final duration = Wf.motion(context, Wf.smooth);
    return Row(
      children: [
        for (var round = 1; round <= game.roundCount; round++) ...[
          if (round > 1) const SizedBox(width: Wf.s1),
          Expanded(
            child: AnimatedContainer(
              duration: duration,
              curve: Wf.curve,
              height: height,
              decoration: BoxDecoration(
                color: _colorFor(round),
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Bar under a live leaderboard with the user's own team (S5 wireframe),
/// in the same turquoise as its YOU row: its place, "Your team is 3rd",
/// how far it is from the next place, and its total.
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
    final detail = this.detail;
    return WfBottomBar(
      key: const ValueKey('my-standing'),
      child: Container(
        padding: const EdgeInsets.all(Wf.s3),
        decoration: BoxDecoration(
          color: Wf.turquoiseSoft,
          borderRadius: BorderRadius.circular(Wf.radiusMd),
          border: Border.all(color: Wf.turquoise.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Wf.turquoise,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$rank',
                style: text.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: Wf.s3),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: Wf.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: Wf.s3),
            AnimatedSwitcher(
              duration: Wf.motion(context, Wf.fast),
              child: Text(
                '$total',
                key: ValueKey(total),
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live (or upcoming) game: the leaderboard. With [tabs] (live game) it
/// sits in a [TabBarView]: the overall one first, then one per round,
/// ranked by that round's points.
class _LiveLeaderboard extends StatelessWidget {
  const _LiveLeaderboard({
    required this.leaderboard,
    required this.currentRound,
    required this.roundCount,
    required this.myTeamId,
    this.tabs = false,
  });

  final List<LeaderboardEntry> leaderboard;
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
      // ▲ / ▼ since the previous round, live games only
      rankChanges: tabs ? rankChanges(leaderboard, currentRound) : const {},
    );
    if (!tabs) return overall;
    return TabBarView(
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
    );
  }
}

/// Table header and one row per team. With `roundCount: 0` only the place,
/// team and [totalLabel] columns (a round tab).
class _Board extends StatelessWidget {
  const _Board({
    required this.leaderboard,
    required this.roundCount,
    required this.myTeamId,
    this.totalLabel = 'TOTAL',
    this.rankChanges = const {},
  });

  final List<LeaderboardEntry> leaderboard;
  final int roundCount;
  final String? myTeamId;
  final String totalLabel;

  /// Places moved since the previous round, by team id (see [rankChanges]).
  final Map<String, int> rankChanges;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LeaderboardHeader(roundCount: roundCount, totalLabel: totalLabel),
        if (leaderboard.isEmpty)
          const Expanded(
            child: EmptyState(
              icon: Icons.groups_rounded,
              message: 'No teams yet',
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: Wf.s6),
              itemCount: leaderboard.length,
              itemBuilder: (context, i) {
                final entry = leaderboard[i];
                return LeaderboardRow(
                  key: ValueKey(entry.teamId),
                  entry: entry,
                  roundCount: roundCount,
                  isMine: entry.teamId == myTeamId,
                  rankChange: rankChanges[entry.teamId],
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
    return EmptyState(
      icon: Icons.hourglass_top_rounded,
      message: 'Round $round has not started yet',
    );
  }
}

/// Finished game (S6): podium with medals for the top 3, the rest of the
/// teams below with their round scores, and a note that the questions are
/// now in Past Questions.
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
      padding: const EdgeInsets.only(bottom: Wf.s4),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Wf.s4),
          child: FinalPodium(leaderboard: leaderboard, myTeamId: myTeamId),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: Wf.s4),
          // full width, like the live table, so 6 rounds still fit
          const Divider(height: 1),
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
          padding: EdgeInsets.fromLTRB(Wf.s4, Wf.s4, Wf.s4, 0),
          child: WfNote(
            'Questions and answers from this game are now in Past Questions.',
            icon: Icons.menu_book_rounded,
          ),
        ),
      ],
    );
  }
}
