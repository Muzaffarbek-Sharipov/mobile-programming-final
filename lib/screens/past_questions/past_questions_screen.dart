import 'package:material_ui/material_ui.dart';

import '../placeholder_screen.dart';

class PastQuestionsScreen extends StatelessWidget {
  const PastQuestionsScreen({super.key, this.gameId});

  final String? gameId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      title: 'Past Questions',
      owner: 'Farrux',
      arguments: {'gameId': gameId},
    );
  }
}
