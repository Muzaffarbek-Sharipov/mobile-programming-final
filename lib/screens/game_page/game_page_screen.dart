import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';

/// Game Page (route `/game`): live or final leaderboard of one game.
///
/// Laid out after the wireframes "S5 · Live game" and "S6 · Final results",
/// with the same greyscale monospace look as the coordinator screens
/// ([WfTheme]).
/// Day 2 (#12): only the header, filled with hard-coded sample data. The
/// leaderboard comes next, and the sample data is swapped for
/// `gamesProvider` / `leaderboardProvider(gameId)` later.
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
        body: ListView(
          children: const [
            _RoundBanner(
              status: status,
              currentRound: _sampleCurrentRound,
              roundCount: _sampleRoundCount,
            ),
          ],
        ),
      ),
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
