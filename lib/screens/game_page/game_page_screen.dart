import 'package:material_ui/material_ui.dart';

import '../placeholder_screen.dart';

class GamePageScreen extends StatelessWidget {
  const GamePageScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Game Page',
      owner: 'Farrux',
      arguments: {'gameId': gameId},
    );
  }
}
