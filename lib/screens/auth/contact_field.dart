import 'package:material_ui/material_ui.dart';

import 'validators.dart';

enum ContactType {
  telegram,
  phone;

  static ContactType of(String contact) =>
      contact.trim().startsWith('+') ? phone : telegram;
}

// Telegram / Phone switch plus the matching text field.
class ContactField extends StatelessWidget {
  const ContactField({
    super.key,
    required this.controller,
    required this.type,
    required this.onTypeChanged,
  });

  final TextEditingController controller;
  final ContactType type;
  final ValueChanged<ContactType> onTypeChanged;

  @override
  Widget build(BuildContext context) {
    final phone = type == ContactType.phone;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Telegram'),
              selected: !phone,
              onSelected: (_) => onTypeChanged(ContactType.telegram),
            ),
            ChoiceChip(
              label: const Text('Phone'),
              selected: phone,
              onSelected: (_) => onTypeChanged(ContactType.phone),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          // new key so the old error doesn't stick when switching type
          key: ValueKey(type),
          controller: controller,
          decoration: InputDecoration(
            labelText: phone ? 'Phone' : 'Telegram',
            hintText: phone ? '+998 90 123 45 67' : '@username',
          ),
          keyboardType: phone ? TextInputType.phone : TextInputType.text,
          textInputAction: TextInputAction.next,
          validator: phone ? Validators.phone : Validators.telegram,
        ),
      ],
    );
  }
}
