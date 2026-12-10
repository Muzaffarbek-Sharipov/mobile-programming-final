import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';

/// Game Page (route `/game`): live or final leaderboard of one game.
///
/// Laid out after the wireframes "S5 · Live game" and "S6 · Final results".
/// Day 2 (#12): only the header, filled with hard-coded sample data. The
/// leaderboard comes next, and the sample data is swapped for
/// `gamesProvider` / `leaderboardProvider(gameId)` once the provider API lands.
class GamePageScreen extends StatelessWidget {
  const GamePageScreen({super.key, required this.gameId});

  final String gameId;

  // Hard-coded until the providers are merged.
  static const _sampleTitle = 'NUU Autumn Cup';
  static const _sampleStatus = GameStatus.live;
  static const _sampleCurrentRound = 3;
  static const _sampleRoundCount = 6;

  @override
  Widget build(BuildContext context) {
    const status = _sampleStatus;
    return Scaffold(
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
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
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
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final isLive = status == GameStatus.live;
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (isLive) ...[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Updates instantly as scores are entered',
                style: muted,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Text(_roundText, style: isLive ? muted : theme.textTheme.labelLarge),
        ],
      ),
    );
  }
}

/// Local stand-in for the shared StatusChip (#11, lib/widgets/).
/// Styled after the wireframes: dark fill for LIVE, light grey otherwise.
/// Replace with the shared widget once it is merged.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final GameStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, background, foreground) = switch (status) {
      GameStatus.upcoming => (
        'UPCOMING',
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      GameStatus.live => ('LIVE', colors.onSurface, colors.surface),
      GameStatus.finished => (
        'FINISHED',
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
