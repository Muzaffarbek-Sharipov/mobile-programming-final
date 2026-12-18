import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';
import 'final_results.dart';

/// Column widths shared by [LeaderboardHeader] and [LeaderboardRow], so the
/// numbers line up under their round. On a 320 dp phone with 6 rounds the
/// team name still gets 296 - 32 - 8 - 6 × 24 - 44 = 68 dp, enough for an
/// ellipsized name plus the YOU badge.
abstract final class _Col {
  static const side = 12.0; // left and right padding
  static const accent = 3.0; // left stripe on your own team's row
  static const rank = 32.0; // 24 dp mark plus 8 dp to the name
  static const mark = 24.0;
  static const gap = 8.0; // between the team name and R1
  static const round = 24.0;
  static const total = 44.0;
}

/// Rank cell: a 24 dp slot at the start of a 32 dp column.
Widget _rankCell(Widget child) => SizedBox(
  width: _Col.rank,
  child: Align(
    alignment: AlignmentDirectional.centerStart,
    child: SizedBox(
      width: _Col.mark,
      child: Center(child: child),
    ),
  ),
);

/// Header above the leaderboard: "# TEAM R1 R2 … TOTAL" on a light strip.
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
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Wf.muted,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: _Col.side),
      decoration: const BoxDecoration(
        color: Wf.fillLight,
        border: Border(bottom: BorderSide(color: Wf.line)),
      ),
      child: Row(
        children: [
          _rankCell(Text('#', style: style)),
          Expanded(child: Text('TEAM', style: style)),
          const SizedBox(width: _Col.gap),
          for (var round = 1; round <= roundCount; round++)
            SizedBox(
              width: _Col.round,
              child: Text('R$round', style: style, textAlign: TextAlign.center),
            ),
          SizedBox(
            width: _Col.total,
            // "POINTS" is a touch wider than the column at some text sizes
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(totalLabel, style: style, textAlign: TextAlign.end),
            ),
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
    this.rankChange,
  });

  final LeaderboardEntry entry;
  final int roundCount;

  /// Places moved since the previous round (live game): ▲1 under the place
  /// for one up, ▼2 for two down. Nothing for 0 or null.
  final int? rankChange;

  /// Shows 🥇🥈🥉 instead of the place for the top 3 (finished games).
  final bool showMedal;

  /// The current user's team: turquoise row with a YOU badge.
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = text.bodyLarge?.copyWith(fontWeight: FontWeight.w600);
    final score = text.bodyLarge;
    final medal = showMedal ? medalFor(entry.rank) : null;

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      // the accent stripe takes its width out of the left padding, so the
      // columns stay lined up with the header
      padding: EdgeInsetsDirectional.only(
        start: isMine ? _Col.side - _Col.accent : _Col.side,
        end: _Col.side,
      ),
      decoration: BoxDecoration(
        color: isMine ? Wf.turquoiseSoft : Wf.card,
        border: BorderDirectional(
          start: isMine
              ? const BorderSide(color: Wf.turquoise, width: _Col.accent)
              : BorderSide.none,
          bottom: const BorderSide(color: Wf.line),
        ),
      ),
      child: Row(
        children: [
          _rankCell(
            medal != null
                ? Text(medal, style: text.titleMedium)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _RankMark(rank: entry.rank),
                      if (rankChange case final change? when change != 0)
                        _RankChange(change: change),
                    ],
                  ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  Flexible(
                    child: Text(
                      entry.teamName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: name,
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 6),
                    // shrinks only if a narrow phone has no room left
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(0, constraints.maxWidth - 6),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: WfBadge('You', dark: true),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: _Col.gap),
          for (var i = 0; i < roundCount; i++)
            SizedBox(
              width: _Col.round,
              child: i < entry.rounds.length
                  ? Text(
                      '${entry.rounds[i]}',
                      style: score,
                      textAlign: TextAlign.center,
                    )
                  : Text(
                      '–',
                      style: score?.copyWith(color: Wf.muted),
                      textAlign: TextAlign.center,
                    ),
            ),
          SizedBox(
            width: _Col.total,
            child: AnimatedSwitcher(
              duration: Wf.motion(context, Wf.fast),
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.centerEnd,
                children: [...previous, ?current],
              ),
              child: Text(
                '${entry.total}',
                key: ValueKey(entry.total),
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.end,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "▲1" in turquoise for places gained, "▼2" in red for places lost.
class _RankChange extends StatelessWidget {
  const _RankChange({required this.change});

  final int change;

  @override
  Widget build(BuildContext context) {
    final up = change > 0;
    final places = change.abs();
    return Semantics(
      label:
          '${up ? 'up' : 'down'} $places ${places == 1 ? 'place' : 'places'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${up ? '▲' : '▼'}$places',
            key: ValueKey('rank-change-$change'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: up ? Wf.turquoise : Wf.danger,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// Place number; the top three sit in a small disc, gold for the leader.
class _RankMark extends StatelessWidget {
  const _RankMark({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontWeight: FontWeight.w700);
    if (rank > 3) {
      return Text('$rank', style: style?.copyWith(color: Wf.muted));
    }
    return Container(
      constraints: const BoxConstraints.tightFor(
        width: _Col.mark,
        height: _Col.mark,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: rank == 1 ? Wf.gold : Wf.fill,
        shape: BoxShape.circle,
      ),
      child: Text('$rank', style: style?.copyWith(color: Wf.ink)),
    );
  }
}
