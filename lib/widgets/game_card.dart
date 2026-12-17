import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../screens/dashboard/wireframe_style.dart';
import 'status_chip.dart';

/// One game in a list (wireframe "S3 · Home"): date box, title,
/// "18:00 · place", a status badge and the "8 spots left" bar.
///
/// ```dart
/// GameCard(
///   game: game,
///   registered: game.isRegistered(myTeam.id),
///   onTap: () => Navigator.pushNamed(context, AppRoutes.gameDetails,
///       arguments: game.id),
/// )
/// ```
///
/// Pass [trailing] to show something else instead of the status badge.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.game,
    this.registered = false,
    this.onTap,
    this.trailing,
  });

  final Game game;
  final bool registered;
  final VoidCallback? onTap;
  final Widget? trailing;

  static final _day = DateFormat('d');
  static final _month = DateFormat('MMM');
  static final _time = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  _DateBox(
                    day: _day.format(game.startTime),
                    month: _month.format(game.startTime).toUpperCase(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          game.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_time.format(game.startTime)} · ${game.place}',
                          // two lines so the place still shows next to a
                          // REGISTERED badge on narrow phones
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(color: Wf.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  trailing ?? StatusChip.forGame(game, registered: registered),
                ],
              ),
              const SizedBox(height: 16),
              _Footer(game: game),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({required this.day, required this.month});

  final String day;
  final String month;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      // grows with the text size instead of a fixed height
      constraints: const BoxConstraints(minWidth: 52, minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Wf.fill,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day,
            style: text.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          Text(month, style: text.labelMedium?.copyWith(color: Wf.muted)),
        ],
      ),
    );
  }
}

// Spots bar for upcoming games, one line of text for the rest.
class _Footer extends StatelessWidget {
  const _Footer({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Wf.muted);
    final teams = game.registeredTeamIds.length;

    if (game.status != GameStatus.upcoming) {
      final line = game.status == GameStatus.live
          ? 'Round ${game.currentRound} of ${game.roundCount} · $teams teams'
          : '$teams teams played';
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(line, style: text),
      );
    }

    final left = game.spotsLeft;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: game.teamLimit == 0
                  ? 0
                  : (teams / game.teamLimit).clamp(0.0, 1.0),
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Text(left == 1 ? '1 spot left' : '$left spots left', style: text),
      ],
    );
  }
}
