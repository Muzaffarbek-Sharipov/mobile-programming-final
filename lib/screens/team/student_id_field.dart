import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard/wireframe_style.dart';

// Student ID input with an add button, used for team invites.
class StudentIdField extends StatelessWidget {
  const StudentIdField({
    super.key,
    required this.controller,
    required this.onAdd,
    this.error,
    this.busy = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final VoidCallback onAdd;
  final String? error;
  final bool busy;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: !busy,
      decoration: InputDecoration(
        labelText: "Teammate's student ID",
        hintText: '240412',
        errorText: error,
        errorMaxLines: 2,
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: Wf.s1 + 2),
          child: AnimatedSwitcher(
            duration: Wf.motion(context, Wf.fast),
            child: busy
                ? const SizedBox.square(
                    key: ValueKey('busy'),
                    dimension: 48,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                : IconButton(
                    key: const ValueKey('add'),
                    tooltip: 'Add teammate',
                    style: IconButton.styleFrom(
                      backgroundColor: Wf.lapisSoft,
                      foregroundColor: Wf.lapis,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Wf.radiusSm),
                      ),
                    ),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    onPressed: onAdd,
                  ),
          ),
        ),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      onChanged: onChanged,
      onSubmitted: (_) => onAdd(),
    );
  }
}
