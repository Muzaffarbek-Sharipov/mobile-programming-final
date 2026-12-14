import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';

/// Medal for the first three places, null for the rest. Teams that tie
/// share a place, so two teams can both get 🥉.
String? medalFor(int rank) => switch (rank) {
  1 => '🥇',
  2 => '🥈',
  3 => '🥉',
  _ => null,
};

/// "Final results" card of a finished game: the top 3 on a podium, 2nd on
/// the left, 1st in the middle, 3rd on the right
/// (wireframe "S6 · Final results").
class FinalPodium extends StatelessWidget {
  const FinalPodium({super.key, required this.leaderboard, this.myTeamId});

  /// The whole sorted leaderboard; only the first three are shown.
  final List<LeaderboardEntry> leaderboard;

  /// The current user's team gets a YOU badge if it is on the podium.
  final String? myTeamId;

  @override
  Widget build(BuildContext context) {
    final top = leaderboard.take(3).toList();
    // Podium order: 2nd, 1st, 3rd.
    final order = [
      if (top.length > 1) (entry: top[1], height: 88.0),
      if (top.isNotEmpty) (entry: top[0], height: 120.0),
      if (top.length > 2) (entry: top[2], height: 64.0),
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: Column(
          children: [
            Text(
              'FINAL RESULTS',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Wf.muted,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, place) in order.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _PodiumPlace(
                      key: ValueKey('podium-${place.entry.teamId}'),
                      entry: place.entry,
                      height: place.height,
                      isMine: place.entry.teamId == myTeamId,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One team on the podium: medal, name, points and the block with its place.
class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({
    super.key,
    required this.entry,
    required this.height,
    required this.isMine,
  });

  final LeaderboardEntry entry;
  final double height;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final first = entry.rank == 1;
    return Column(
      children: [
        Container(
          width: first ? 56 : 44,
          height: first ? 56 : 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Wf.fill,
            shape: BoxShape.circle,
          ),
          child: Text(
            medalFor(entry.rank) ?? '${entry.rank}',
            style: TextStyle(fontSize: first ? 28 : 22),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          entry.teamName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          '${entry.total} pts',
          style: text.bodyMedium?.copyWith(color: Wf.muted),
        ),
        if (isMine) ...[
          const SizedBox(height: 4),
          const WfBadge('You', dark: true),
        ],
        const SizedBox(height: 8),
        Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: first ? Wf.ink : Wf.fill,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Text(
            '${entry.rank}',
            style: text.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: first ? Colors.white : Wf.ink,
            ),
          ),
        ),
      ],
    );
  }
}
