import 'package:material_ui/material_ui.dart';

import '../placeholder_screen.dart';

class GameControlScreen extends StatelessWidget {
  const GameControlScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Game Control',
      owner: 'Aslbek',
      arguments: {'gameId': gameId},
    );
  }
}
