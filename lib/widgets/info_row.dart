import 'package:material_ui/material_ui.dart';

import '../screens/dashboard/wireframe_style.dart';

/// Icon tile on the left, label and a grey value under it, like the
/// "Date and time" and "Place" rows on Game Details.
///
/// ```dart
/// InfoRow(
///   icon: Icons.place_rounded,
///   label: 'Place',
///   value: game.place,
/// )
/// ```
///
/// [child] goes under the value, e.g. a progress bar.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.child,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? child;

  static const _tile = 40.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Wf.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WfIconTile(icon, size: _tile),
          const SizedBox(width: Wf.s3),
          Expanded(
            // at least as tall as the tile, so a lone label sits centred
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _tile),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      value!,
                      style: text.bodyMedium?.copyWith(color: Wf.muted),
                    ),
                  ],
                  if (child != null) ...[const SizedBox(height: Wf.s2), child!],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
