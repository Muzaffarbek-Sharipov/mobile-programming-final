import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/screens/game_page/game_page_screen.dart';

void main() {
  testWidgets('Game Page header follows the S5 live-game wireframe', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: GamePageScreen(gameId: 'g1')),
    );

    // App bar: overline, game title and LIVE chip.
    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.text('Game Page')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: appBar, matching: find.text('NUU Autumn Cup')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: appBar, matching: find.text('LIVE')),
      findsOneWidget,
    );

    // Round banner under the app bar.
    expect(
      find.text('Updates instantly as scores are entered'),
      findsOneWidget,
    );
    expect(find.text('Round 3 of 6'), findsOneWidget);
  });
}
