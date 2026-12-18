import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';
import 'final_results.dart';

/// Column widths shared by [LeaderboardHeader] and [LeaderboardRow], so the
/// numbers line up under their round. Sized so 6 rounds still leave room
/// for the team name on a 360 dp wide phone.
abstract final class _Col {
  static const rank = 26.0;
  static const round = 26.0;
  static const total = 46.0;
  static const gap = 6.0; // between the team name and R1
  static const padding = EdgeInsets.symmetric(horizontal: 12);
}

/// Grey header above the leaderboard: "# TEAM R1 R2 … TOTAL"
/// (wireframe S5 · Live game).
class LeaderboardHeader extends StatelessWidget {
  const LeaderboardHeader({
    super.key,
    required this.roundCount,
    this.totalLabel = 'TOTAL',
  });

  final int roundCount;

  /// Label of the last column; a round tab shows "POINTS".
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: Wf.muted,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
    );
    return Container(
      color: Wf.fillLight,
      padding: _Col.padding,
      height: 40,
      child: Row(
        children: [
          SizedBox(
            width: _Col.rank,
            child: Text('#', style: style),
          ),
          Expanded(child: Text('TEAM', style: style)),
          const SizedBox(width: _Col.gap),
          for (var round = 1; round <= roundCount; round++)
            SizedBox(
              width: _Col.round,
              child: Text('R$round', style: style, textAlign: TextAlign.center),
            ),
          SizedBox(
            width: _Col.total,
            child: Text(totalLabel, style: style, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

/// One team on the leaderboard: rank, team name, points per round and
/// total. Rounds the team has no score for yet show "–".
///
/// Give each row `ValueKey(entry.teamId)` so a row keeps its state when
/// teams change places.
class LeaderboardRow extends StatelessWidget {
  const LeaderboardRow({
    super.key,
    required this.entry,
    required this.roundCount,
    this.showMedal = false,
    this.isMine = false,
  });

  final LeaderboardEntry entry;
  final int roundCount;

  /// Shows 🥇🥈🥉 instead of the place for the top 3 (finished games).
  final bool showMedal;

  /// The current user's team: grey row with a YOU badge (S5 wireframe).
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bold = text.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    final score = text.bodyLarge;
    return Container(
      color: isMine ? Wf.fill : Wf.card,
      padding: _Col.padding,
      height: 52,
      child: Row(
        children: [
          SizedBox(
            width: _Col.rank,
            child: Text(
              (showMedal ? medalFor(entry.rank) : null) ?? '${entry.rank}',
              style: bold,
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    entry.teamName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: bold,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 8),
                  const WfBadge('You', dark: true),
                ],
              ],
            ),
          ),
          const SizedBox(width: _Col.gap),
          for (var i = 0; i < roundCount; i++)
            SizedBox(
              width: _Col.round,
              child: Text(
                i < entry.rounds.length ? '${entry.rounds[i]}' : '–',
                style: score,
                textAlign: TextAlign.center,
              ),
            ),
          SizedBox(
            width: _Col.total,
            child: Text(
              '${entry.total}',
              style: bold,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
