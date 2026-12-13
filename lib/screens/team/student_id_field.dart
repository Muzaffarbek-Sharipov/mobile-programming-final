import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
        suffixIcon: busy
            ? const Padding(
                padding: EdgeInsets.all(14),
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : IconButton(
                tooltip: 'Add teammate',
                icon: const Icon(Icons.person_add_alt),
                onPressed: onAdd,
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
