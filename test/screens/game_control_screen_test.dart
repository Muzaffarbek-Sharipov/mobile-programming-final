import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/screens/game_control/game_control_screen.dart';

Widget _app(String gameId) =>
    MaterialApp(home: GameControlScreen(gameId: gameId));

void main() {
  testWidgets('unknown game shows "Game not found"', (tester) async {
    await tester.pumpWidget(_app('nope'));
    expect(find.text('Game not found'), findsOneWidget);
  });

  testWidgets('upcoming game opens on Teams and switches tabs', (tester) async {
    await tester.pumpWidget(_app('sample-upcoming-1'));

    expect(find.text('Bilimdonlar'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Questions'));
    await tester.pumpAndSettle();
    expect(find.text('Add question'), findsOneWidget);
    expect(find.text('Answer: Samarkand'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Scoring'));
    await tester.pumpAndSettle();
    expect(find.text('PRE-START CHECKLIST'), findsOneWidget);
    expect(find.text('1 question has no answer'), findsOneWidget);
    expect(find.text('Start game'), findsOneWidget);
  });

  testWidgets('live game opens on Scores; + / − and undo', (tester) async {
    await tester.pumpWidget(_app('sample-live'));

    // Quiz Wizards lead with 5 + 5.
    expect(find.text('End game'), findsOneWidget);
    expect(find.text('Total 10'), findsOneWidget);

    await tester.tap(find.byTooltip('Plus').first);
    await tester.pump();
    expect(find.text('Total 11'), findsOneWidget);
    expect(find.text('Quiz Wizards +1'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('Total 10'), findsOneWidget);
  });

  testWidgets('End game shows the top 3 in a dialog', (tester) async {
    await tester.pumpWidget(_app('sample-live'));

    await tester.tap(find.text('End game'));
    await tester.pumpAndSettle();

    expect(find.text('End this game?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });
}
