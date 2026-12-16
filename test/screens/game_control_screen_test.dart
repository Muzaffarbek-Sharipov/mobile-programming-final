import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/game_control/game_control_screen.dart';

import 'coordinator_harness.dart';

Game _game(ProviderContainer container, String gameId) =>
    container.read(gamesProvider).value!.firstWhere((g) => g.id == gameId);

List<Question> _questions(ProviderContainer container, String gameId) => [
  for (final q in container.read(questionsProvider).value!)
    if (q.gameId == gameId) q,
];

// The row (score buttons and all) of one team on the Scoring tab.
Finder _rowOf(String team) =>
    find.ancestor(of: find.text(team), matching: find.byType(Row)).first;

Finder _inRow(String team, Finder finder) =>
    find.descendant(of: _rowOf(team), matching: finder);

ButtonStyleButton _undoButton(WidgetTester tester) => tester.widget(
  find.ancestor(
    of: find.text('Undo'),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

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

  group('Questions tab', () {
    testWidgets('Add question needs a question and an answer', (tester) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(
          gameId: 'g1',
          initialTab: GameControlTab.questions,
        ),
      );
      final before = _questions(container, 'g1').length;

      await tester.tap(find.text('Add question'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the question'), findsOneWidget);
      expect(find.text('Enter the answer'), findsOneWidget);
      expect(_questions(container, 'g1').length, before);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Type the question'),
        'What is the capital of Uzbekistan?',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Correct answer'),
        'Tashkent',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final added = _questions(
        container,
        'g1',
      ).firstWhere((q) => q.text.startsWith('What is the capital'));
      expect(added.text, 'What is the capital of Uzbekistan?');
      expect(added.answer, 'Tashkent');
      expect(added.round, 1);
      expect(find.text('Question added'), findsOneWidget);
      expect(find.text('What is the capital of Uzbekistan?'), findsOneWidget);
    });

    testWidgets('Save and add another keeps the sheet on the same round', (
      tester,
    ) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(
          gameId: 'g1',
          initialTab: GameControlTab.questions,
        ),
      );

      // Round 2 is picked on the tab, so the sheet opens on round 2.
      await tester.tap(find.text('Round 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add question'));
      await tester.pumpAndSettle();

      for (final (q, a) in [('Q one', 'A one'), ('Q two', 'A two')]) {
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Type the question'),
          q,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Correct answer'),
          a,
        );
        await tester.tap(find.text('Save & add more'));
        await tester.pumpAndSettle();
      }
      expect(find.text('2 saved'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('2 questions added'), findsOneWidget);
      final rounds = [
        for (final q in _questions(container, 'g1'))
          if (q.text.startsWith('Q ')) q.round,
      ];
      expect(rounds, [2, 2]);
    });

    testWidgets('swipe deletes a question and Undo brings it back', (
      tester,
    ) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(
          gameId: 'g1',
          initialTab: GameControlTab.questions,
        ),
      );
      const text = 'What is the chemical symbol for gold?';
      final before = _questions(container, 'g1').length;

      await tester.drag(find.text(text), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
      expect(_questions(container, 'g1').length, before - 1);
      expect(find.text('Question deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(_questions(container, 'g1').length, before);
    });
  });

  group('Scoring tab', () {
    // g3 is live in round 2. Round 2 scores: Bilimdonlar 2, Quiz Wizards 3,
    // Chaqmoq 1, NUU Owls 0, Mantiq 1.

    testWidgets('+ and − save the score, Undo reverts it', (tester) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );
      expect(_undoButton(tester).onPressed, isNull);

      await tester.tap(_inRow('Quiz Wizards', find.byTooltip('Plus')));
      await tester.pumpAndSettle();
      expect(_game(container, 'g3').scores['t2'], [5, 4]);
      expect(find.text('Total 9'), findsOneWidget);
      expect(find.text('Quiz Wizards +1'), findsOneWidget);
      expect(_undoButton(tester).onPressed, isNotNull);

      await tester.tap(_inRow('Chaqmoq', find.byTooltip('Minus')));
      await tester.pumpAndSettle();
      expect(_game(container, 'g3').scores['t3'], [3, 0]);

      // Two undos in a row, newest first.
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(_game(container, 'g3').scores['t3'], [3, 1]);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(_game(container, 'g3').scores['t2'], [5, 3]);
      expect(_undoButton(tester).onPressed, isNull);
    });

    testWidgets('− at 0 does nothing', (tester) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );

      await tester.tap(_inRow('NUU Owls', find.byTooltip('Minus')));
      await tester.pumpAndSettle();

      expect(_game(container, 'g3').scores['t4'], [4, 0]);
      expect(_undoButton(tester).onPressed, isNull);
    });

    testWidgets('step 5 adds five points', (tester) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );

      await tester.tap(find.byKey(const ValueKey('step-5')));
      await tester.pump();
      await tester.tap(_inRow('Mantiq', find.byTooltip('Plus')));
      await tester.pumpAndSettle();

      expect(_game(container, 'g3').scores['t5'], [2, 6]);
    });

    testWidgets('tap a score to type it, only whole numbers ≥ 0', (
      tester,
    ) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );

      await tester.tap(_inRow('Bilimdonlar', find.byTooltip('Type a score')));
      await tester.pumpAndSettle();
      expect(find.text('Bilimdonlar · Round 2'), findsOneWidget);

      for (final bad in ['-1', '2.5', 'abc', '']) {
        await tester.enterText(find.byType(TextFormField), bad);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(
          find.text('Whole number, 0 or more'),
          findsOneWidget,
          reason: bad,
        );
      }

      await tester.enterText(find.byType(TextFormField), '7');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(_game(container, 'g3').scores['t1'], [4, 7]);
      expect(find.text('Bilimdonlar +5'), findsOneWidget);
    });

    testWidgets('a score change re-sorts the students\' leaderboard', (
      tester,
    ) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );
      expect(container.read(leaderboardProvider('g3')).first.teamId, 't2');

      // Bilimdonlar 4 + 2 = 6 → 4 + 10 = 14, ahead of Quiz Wizards (8).
      await tester.tap(_inRow('Bilimdonlar', find.byTooltip('Type a score')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '10');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final board = container.read(leaderboardProvider('g3'));
      expect(board.first.teamId, 't1');
      expect(board.first.total, 14);
      // The coordinator's rows don't move while scoring.
      expect(
        tester.getTopLeft(find.text('Bilimdonlar')).dy,
        lessThan(tester.getTopLeft(find.text('Quiz Wizards')).dy),
      );
    });

    testWidgets('a round that has not started asks before starting it', (
      tester,
    ) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );

      await tester.tap(find.text('Round 3'));
      await tester.pumpAndSettle();
      expect(find.text('Start round 3?'), findsOneWidget);

      // Cancel: still scoring round 2.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(_inRow('Mantiq', find.byTooltip('Plus')));
      await tester.pumpAndSettle();
      expect(_game(container, 'g3').currentRound, 2);
      expect(_game(container, 'g3').scores['t5'], [2, 2]);
    });

    testWidgets('a finished game shows final totals, no buttons', (
      tester,
    ) async {
      await pumpAsCoordinator(
        tester,
        const GameControlScreen(
          gameId: 'g5',
          initialTab: GameControlTab.scoring,
        ),
      );

      expect(find.byTooltip('Plus'), findsNothing);
      expect(find.text('Undo'), findsNothing);
      // Quiz Wizards won #5 with 10.
      expect(
        tester.getTopLeft(find.text('Quiz Wizards')).dy,
        lessThan(tester.getTopLeft(find.text('Bilimdonlar')).dy),
      );
    });
  });

  group('Game flow', () {
    Finder dialogButton(String label) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, label),
    );

    testWidgets('Next round asks, then moves the game on', (tester) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );

      await tester.tap(find.text('Next round'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Start round 3'));
      await tester.pumpAndSettle();

      expect(_game(container, 'g3').currentRound, 3);
      expect(find.text('Round 3 started'), findsOneWidget);
      // Last round: the button turns into End game, + scores round 3.
      expect(find.widgetWithText(FilledButton, 'End game'), findsOneWidget);
      await tester.tap(_inRow('Mantiq', find.byTooltip('Plus')));
      await tester.pumpAndSettle();
      expect(_game(container, 'g3').scores['t5'], [2, 1, 1]);
    });

    testWidgets('End game finishes it and publishes the questions', (
      tester,
    ) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(gameId: 'g3'),
      );

      await tester.tap(find.text('End game'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('End game'));
      await tester.pumpAndSettle();

      expect(_game(container, 'g3').status, GameStatus.finished);
      expect(find.textContaining('Questions are in Past Questions'), findsOne);
      expect(find.text('FINISHED'), findsOneWidget);
      // Scores are locked.
      expect(find.byTooltip('Plus'), findsNothing);
    });

    testWidgets('Start game is refused while another game is live', (
      tester,
    ) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(
          gameId: 'g1',
          initialTab: GameControlTab.scoring,
        ),
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Start game'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Start game'));
      await tester.pumpAndSettle();

      expect(_game(container, 'g1').status, GameStatus.upcoming);
      expect(
        find.text('"NUU Zakovat Cup: Autumn Final" is still live'),
        findsOneWidget,
      );
    });

    testWidgets('Start game goes live in the picked round', (tester) async {
      final container = await pumpAsCoordinator(
        tester,
        const GameControlScreen(
          gameId: 'g1',
          initialTab: GameControlTab.scoring,
        ),
      );
      // Only one game can be live: finish g3 first.
      await container.read(gamesProvider.notifier).endGame('g3');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Round 2'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Start game'));
      await tester.pumpAndSettle();
      expect(find.text('Start Weekly Zakovat #7?'), findsOneWidget);
      await tester.tap(dialogButton('Start game'));
      await tester.pumpAndSettle();

      final game = _game(container, 'g1');
      expect(game.status, GameStatus.live);
      expect(game.currentRound, 2);
      expect(find.text('Weekly Zakovat #7 is live'), findsOneWidget);
      // The tab turns into the scoring view.
      expect(find.byTooltip('Plus'), findsWidgets);
    });

    testWidgets('Delete asks, deletes and closes Game Control', (tester) async {
      final container = await pumpAsCoordinator(
        tester,
        // Stands in for the Dashboard: the SnackBar shows on its Scaffold
        // after Game Control closes.
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => GameControlScreen.open(context, 'g4'),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Manage game'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete game'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Weekly Zakovat #6?'), findsOneWidget);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();

      expect(
        container.read(gamesProvider).value!.any((g) => g.id == 'g4'),
        isFalse,
      );
      expect(find.byType(GameControlScreen), findsNothing);
      expect(find.text('Weekly Zakovat #6 deleted'), findsOneWidget);
    });

    testWidgets('a live game can be neither edited nor deleted', (
      tester,
    ) async {
      await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'g3'));

      await tester.tap(find.byTooltip('Manage game'));
      await tester.pumpAndSettle();

      ListTile tile(String title) =>
          tester.widget(find.widgetWithText(ListTile, title));
      expect(tile('Edit game').enabled, isFalse);
      expect(tile('Delete game').enabled, isFalse);
    });

    testWidgets('Edit game opens the form with the game filled in', (
      tester,
    ) async {
      await pumpAsCoordinator(tester, const GameControlScreen(gameId: 'g1'));

      await tester.tap(find.byTooltip('Manage game'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit game'));
      await tester.pumpAndSettle();

      expect(find.text('Save changes'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Weekly Zakovat #7'),
        findsOneWidget,
      );
    });
  });
}
