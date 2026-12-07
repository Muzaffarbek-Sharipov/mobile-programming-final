import 'package:material_ui/material_ui.dart';

import '../placeholder_screen.dart';

class GameDetailsScreen extends StatelessWidget {
  const GameDetailsScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Game Details',
      owner: 'Shamsiddin',
      arguments: {'gameId': gameId},
    );
  }
}
