import 'package:material_ui/material_ui.dart';

import '../placeholder_screen.dart';

class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key, this.fromRegistration = false});

  final bool fromRegistration;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Team',
      owner: 'Muzaffarbek',
      arguments: {'fromRegistration': fromRegistration},
    );
  }
}
