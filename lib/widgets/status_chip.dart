import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../screens/dashboard/wireframe_style.dart';

/// What a game looks like to the current student.
enum GameBadge { registered, live, open, full, closed, finished }

/// Uppercase status badge for a game, drawn with [WfBadge].
///
/// Use [StatusChip.forGame] to pick the right one:
///
/// ```dart
/// StatusChip.forGame(game, registered: game.isRegistered(myTeam.id))
/// const StatusChip(GameBadge.live)
/// ```
class StatusChip extends StatelessWidget {
  const StatusChip(this.badge, {super.key, this.onGrey = false});

  StatusChip.forGame(
    Game game, {
    Key? key,
    bool registered = false,
    bool onGrey = false,
  }) : this(
         badgeFor(game, registered: registered),
         key: key,
         onGrey: onGrey,
       );

  final GameBadge badge;
  final bool onGrey;

  static GameBadge badgeFor(Game game, {bool registered = false}) {
    return switch (game.status) {
      GameStatus.live => GameBadge.live,
      GameStatus.finished => GameBadge.finished,
      GameStatus.upcoming when registered => GameBadge.registered,
      GameStatus.upcoming when game.isFull => GameBadge.full,
      GameStatus.upcoming when !game.isRegistrationOpen => GameBadge.closed,
      GameStatus.upcoming => GameBadge.open,
    };
  }

  @override
  Widget build(BuildContext context) {
    final dark = badge == GameBadge.registered || badge == GameBadge.live;
    return WfBadge(badge.name, dark: dark, onGrey: onGrey);
  }
}
