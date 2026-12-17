import 'package:material_ui/material_ui.dart';

import '../dashboard/wireframe_style.dart';

/// "Aziza Karimova" → "AK".
String initialsOf(String name) => name
    .split(' ')
    .where((p) => p.isNotEmpty)
    .take(2)
    .map((p) => p[0])
    .join()
    .toUpperCase();

/// Light blue circle (or rounded square) with someone's initials. [ring]
/// draws a thin outline around it with a small gap, e.g. gold for captains.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(
    this.name, {
    super.key,
    this.size = 40,
    this.ring,
    this.faded = false,
    this.square = false,
  });

  final String name;
  final double size;
  final Color? ring;
  final bool faded;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shape = square
        ? BoxDecoration(
            color: faded ? Wf.fillLight : Wf.lapisSoft,
            borderRadius: BorderRadius.circular(Wf.radiusMd),
          )
        : BoxDecoration(
            color: faded ? Wf.fillLight : Wf.lapisSoft,
            shape: BoxShape.circle,
          );
    final style = (size >= 56 ? text.headlineSmall : text.labelLarge)?.copyWith(
      color: faded ? Wf.muted : Wf.lapis,
      fontWeight: FontWeight.w800,
    );

    Widget face = DecoratedBox(
      decoration: shape,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Wf.s1),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(initialsOf(name), style: style, maxLines: 1),
          ),
        ),
      ),
    );

    if (ring case final ring?) {
      face = DecoratedBox(
        decoration: BoxDecoration(
          shape: square ? BoxShape.rectangle : BoxShape.circle,
          borderRadius: square ? BorderRadius.circular(Wf.radiusMd + 3) : null,
          border: Border.all(color: ring, width: 2),
        ),
        child: Padding(padding: const EdgeInsets.all(3), child: face),
      );
    }

    // the name is right next to it, so screen readers skip the letters
    return ExcludeSemantics(
      child: SizedBox.square(dimension: size, child: face),
    );
  }
}
