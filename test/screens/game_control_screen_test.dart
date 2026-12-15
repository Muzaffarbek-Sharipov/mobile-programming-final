import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/game_control/game_control_screen.dart';

import 'coordinator_harness.dart';

List<String> _registered(ProviderContainer container, String gameId) =>
    container
        .read(gamesProvider)
        .value!
        .firstWhere((g) => g.id == gameId)
        .registeredTeamIds;

void main() {
  testWidgets('unknown game shows "Game not found"', (tester) async {
    await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'nope'));
    expect(find.text('Game not found'), findsOneWidget);
  });

  testWidgets('upcoming game opens on Teams with members', (tester) async {
    await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'g1'));

    expect(find.text('Registered teams'), findsOneWidget);
    expect(find.text('/ 12 teams'), findsOneWidget);
    // The first team is open: captain first, with contact.
    expect(find.text('Aziza Karimova'), findsOneWidget);
    expect(find.text('CAPTAIN'), findsOneWidget);
    expect(find.text('@aziza_k'), findsOneWidget);
    expect(find.text('Quiz Wizards'), findsOneWidget);
    expect(find.text('Chaqmoq'), findsOneWidget);
  });

  testWidgets('search finds a team by a member name', (tester) async {
    await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'g1'));

    await tester.enterText(find.byType(TextField), 'kamola');
    await tester.pumpAndSettle();

    expect(find.text('Quiz Wizards'), findsOneWidget);
    expect(find.text('Bilimdonlar'), findsNothing);
  });

  testWidgets('Remove team asks first, then removes it', (tester) async {
    final container = await pumpAsCoordinator(
      tester,
      const GameControlScreen(gameId: 'g1'),
    );

    // Bilimdonlar is expanded, so its Remove button is the visible one.
    await tester.tap(find.text('Remove team'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Bilimdonlar?'), findsOneWidget);

    // Cancel keeps it.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(_registered(container, 'g1'), ['t1', 't2', 't3']);

    await tester.tap(find.text('Remove team'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    expect(_registered(container, 'g1'), ['t2', 't3']);
    expect(find.text('Bilimdonlar removed'), findsOneWidget);
    expect(find.text('Bilimdonlar'), findsNothing);
  });

  testWidgets('a finished game has no Remove team', (tester) async {
    await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'g4'));
    expect(find.text('Bilimdonlar'), findsOneWidget);
    expect(find.text('Remove team'), findsNothing);
  });

  testWidgets('live game opens on Scoring with real scores', (tester) async {
    await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'g3'));

    // Quiz Wizards: 5 + 3.
    expect(find.text('Total 8'), findsOneWidget);
    expect(find.text('End game'), findsOneWidget);
  });

  testWidgets('End game dialog lists the top of the leaderboard', (
    tester,
  ) async {
    await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'g3'));

    await tester.tap(find.text('End game'));
    await tester.pumpAndSettle();

    expect(find.text('End this game?'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Quiz Wizards'),
      ),
      findsOneWidget,
    );
  });
}
