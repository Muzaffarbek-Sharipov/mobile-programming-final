import 'package:material_ui/material_ui.dart';

import '../screens/dashboard/wireframe_style.dart';

/// Icon on the left, bold label and a grey value under it, like the
/// "Date and time" and "Place" rows on Game Details.
///
/// ```dart
/// InfoRow(
///   icon: Icons.place_outlined,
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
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
                if (child != null) ...[const SizedBox(height: 8), child!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
