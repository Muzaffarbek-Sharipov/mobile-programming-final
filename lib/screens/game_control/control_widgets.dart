import 'package:material_ui/material_ui.dart';

import '../dashboard/wireframe_style.dart';

/// Small pieces shared by the Game Control tabs and dialogs.

/// "Round 1 | Round 2 | …" on a [WfSegmented]. Rounds are 1-based here.
/// With more rounds than fit, the pill scrolls sideways instead of
/// squeezing the labels.
class RoundPicker extends StatelessWidget {
  const RoundPicker({
    super.key,
    required this.count,
    required this.selected,
    required this.onSelected,
    this.enabledCount,
    this.onLockedSelected,
  });

  final int count;
  final int selected;
  final ValueChanged<int> onSelected;
  final int? enabledCount;
  final ValueChanged<int>? onLockedSelected;

  @override
  Widget build(BuildContext context) {
    final locked = onLockedSelected;
    final pill = WfSegmented(
      labels: [for (var r = 1; r <= count; r++) 'Round $r'],
      selected: selected - 1,
      enabledCount: enabledCount,
      onSelected: (i) => onSelected(i + 1),
      onLockedSelected: locked == null ? null : (i) => locked(i + 1),
    );
    final segment = MediaQuery.textScalerOf(context).scale(72);

    return LayoutBuilder(
      builder: (context, constraints) {
        final needed = segment * count + Wf.s2;
        if (needed <= constraints.maxWidth) return pill;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: needed, child: pill),
        );
      },
    );
  }
}

/// Place in the standings as a small tile; the leader's is gold.
class RankTile extends StatelessWidget {
  const RankTile(this.rank, {super.key, this.size = 32});

  final int rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final first = rank == 1;
    return AnimatedContainer(
      duration: Wf.motion(context, Wf.smooth),
      curve: Wf.curve,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: first ? Wf.goldSoft : Wf.fillLight,
        borderRadius: BorderRadius.circular(Wf.radiusSm),
      ),
      child: Text(
        '$rank',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: first ? Wf.ink : Wf.muted,
        ),
      ),
    );
  }
}

/// A number that slides up into place when it changes, so a score tick is
/// easy to see. Settles after [Wf.fast].
class TickingText extends StatelessWidget {
  const TickingText(
    this.text, {
    super.key,
    this.style,
    this.alignment = Alignment.center,
  });

  final String text;
  final TextStyle? style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Wf.motion(context, Wf.fast),
      switchInCurve: Wf.curve,
      switchOutCurve: Wf.curve,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.35),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text(text, key: ValueKey(text), style: style),
    );
  }
}

/// Dialog buttons: the safe choice as a quiet text button, the confirm
/// action filled. [danger] makes it red, for things that delete or end.
List<Widget> dialogActions({
  required String confirm,
  required VoidCallback onCancel,
  required VoidCallback onConfirm,
  bool danger = false,
}) => [
  TextButton(
    style: TextButton.styleFrom(
      foregroundColor: Wf.muted,
      minimumSize: const Size(64, 48),
    ),
    onPressed: onCancel,
    child: const Text('Cancel'),
  ),
  WfPressable(
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: danger ? Wf.danger : Wf.lapis,
        minimumSize: const Size(96, 48),
        padding: const EdgeInsets.symmetric(horizontal: Wf.s5),
      ),
      onPressed: onConfirm,
      child: Text(confirm),
    ),
  ),
];
