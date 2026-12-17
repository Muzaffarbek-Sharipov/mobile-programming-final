import 'package:material_ui/material_ui.dart';

import '../dashboard/wireframe_style.dart';

/// Full-width button for things that end something (log out, leave team):
/// red text on white with a soft red outline, so it reads as final without
/// shouting.
class DangerButton extends StatelessWidget {
  const DangerButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return WfPressable(
      enabled: onPressed != null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Wf.card,
          foregroundColor: Wf.danger,
          overlayColor: Wf.danger,
          side: BorderSide(
            color: onPressed == null
                ? Wf.line
                : Wf.danger.withValues(alpha: 0.4),
          ),
          padding: const EdgeInsets.symmetric(horizontal: Wf.s3),
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
