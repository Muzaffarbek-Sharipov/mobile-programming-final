import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../screens/dashboard/wireframe_style.dart';
import 'status_chip.dart';

/// One game in a list (wireframe "S3 · Home"): date tile, title and time,
/// a status badge, then the place and how many teams are in.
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

  static final _time = DateFormat('EEE · HH:mm');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // registered games get a quiet turquoise edge, nothing louder
    final edge = registered ? Wf.turquoise.withValues(alpha: 0.45) : Wf.line;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Wf.radius),
        side: BorderSide(color: edge, width: registered ? 1.5 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Wf.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GameDateBox(game: game, registered: registered),
                  const SizedBox(width: Wf.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // time shares the line with the badge, so the
                        // title below gets the full width on narrow phones
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _time.format(game.startTime),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelLarge?.copyWith(
                                  color: Wf.muted,
                                ),
                              ),
                            ),
                            const SizedBox(width: Wf.s2),
                            trailing ??
                                StatusChip.forGame(
                                  game,
                                  registered: registered,
                                ),
                          ],
                        ),
                        const SizedBox(height: Wf.s1 + 2),
                        Text(
                          game.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Wf.s3),
              _Meta(
                icon: Icons.place_rounded,
                child: Text(
                  game.place,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium,
                ),
              ),
              const SizedBox(height: Wf.s2),
              _Teams(game: game, registered: registered),
            ],
          ),
        ),
      ),
    );
  }
}

/// Day and month in a small tinted tile, e.g. "17 / DEC". Turquoise when
/// the team is in, gold while live, grey once it's over.
class GameDateBox extends StatelessWidget {
  const GameDateBox({
    super.key,
    required this.game,
    this.registered = false,
    this.size = 52,
  });

  final Game game;
  final bool registered;
  final double size;

  static final _day = DateFormat('d');
  static final _month = DateFormat('MMM');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (Color bg, Color fg) = switch (game.status) {
      GameStatus.live => (Wf.goldSoft, Wf.ink),
      GameStatus.finished => (Wf.fillLight, Wf.muted),
      _ when registered => (Wf.turquoiseSoft, Wf.ink),
      _ => (Wf.lapisSoft, Wf.ink),
    };
    final accent = switch (game.status) {
      GameStatus.finished => Wf.muted,
      _ when registered => Wf.turquoise,
      GameStatus.live => Wf.ink,
      _ => Wf.lapis,
    };
    final big = size > 56;

    return AnimatedContainer(
      duration: Wf.motion(context, Wf.smooth),
      curve: Wf.curve,
      // grows with the text size instead of a fixed height
      constraints: BoxConstraints(minWidth: size, minHeight: size + 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Wf.radiusSm + 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _day.format(game.startTime),
            style: (big ? text.headlineSmall : text.titleLarge)?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.1,
              color: fg,
            ),
          ),
          Text(
            _month.format(game.startTime).toUpperCase(),
            style: text.labelMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

// Icon column the same width as the date tile, so icons sit under it and
// the text lines up with the title.
class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.child});

  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Center(child: Icon(icon, size: 20, color: Wf.muted)),
        ),
        const SizedBox(width: Wf.s3),
        Expanded(child: child),
      ],
    );
  }
}

// Spots bar for upcoming games, one line of text for the rest.
class _Teams extends StatelessWidget {
  const _Teams({required this.game, required this.registered});

  final Game game;
  final bool registered;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Wf.muted);
    final teams = game.registeredTeamIds.length;

    if (game.status != GameStatus.upcoming) {
      final line = game.status == GameStatus.live
          ? 'Round ${game.currentRound} of ${game.roundCount} · $teams teams'
          : '$teams teams played';
      return _Meta(
        icon: Icons.groups_rounded,
        child: Text(
          line,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text,
        ),
      );
    }

    final left = game.spotsLeft;
    return _Meta(
      icon: Icons.groups_rounded,
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: game.teamLimit == 0
                    ? 0
                    : (teams / game.teamLimit).clamp(0.0, 1.0),
                minHeight: 6,
                color: registered ? Wf.turquoise : Wf.lapis,
              ),
            ),
          ),
          const SizedBox(width: Wf.s3),
          Text(left == 1 ? '1 spot left' : '$left spots left', style: text),
        ],
      ),
    );
  }
}
