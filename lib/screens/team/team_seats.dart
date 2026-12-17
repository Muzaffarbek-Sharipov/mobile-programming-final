import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';

/// One short bar per spot in a team: filled for players, half-tone for
/// pending invites, faint for free spots. The text next to it says the
/// same, so it's hidden from screen readers.
class TeamSeats extends StatelessWidget {
  const TeamSeats({
    super.key,
    required this.taken,
    this.pending = 0,
    this.onDark = false,
  });

  final int taken;
  final int pending;
  final bool onDark;

  Color _color(int i) {
    if (i < taken) return onDark ? Wf.turquoise : Wf.lapis;
    if (i < taken + pending) {
      return onDark
          ? Colors.white.withValues(alpha: 0.45)
          : Wf.lapis.withValues(alpha: 0.35);
    }
    return onDark ? Colors.white.withValues(alpha: 0.14) : Wf.fill;
  }

  @override
  Widget build(BuildContext context) {
    final duration = Wf.motion(context, Wf.smooth);
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < Team.maxSize; i++) ...[
            if (i > 0) const SizedBox(width: Wf.s1 + 2),
            Expanded(
              child: AnimatedContainer(
                duration: duration,
                curve: Wf.curve,
                height: 8,
                decoration: BoxDecoration(
                  color: _color(i),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
