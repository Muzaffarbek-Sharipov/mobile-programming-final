import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/screens/past_questions/past_questions_screen.dart';

void main() {
  test('groupByGameAndRound groups by game, then by round', () {
    Question q(String id, String game, int round) =>
        Question(id: id, gameId: game, round: round, text: id, answer: '');

    final groups = groupByGameAndRound([
      q('a', 'g1', 2),
      q('b', 'g2', 1),
      q('c', 'g1', 1),
      q('d', 'g1', 2),
    ]);

    expect(groups.map((g) => g.gameId), ['g1', 'g2']);
    expect(groups[0].rounds.map((r) => r.round), [1, 2]);
    expect(groups[0].rounds[0].questions.map((q) => q.id), ['c']);
    expect(groups[0].rounds[1].questions.map((q) => q.id), ['a', 'd']);
    expect(groups[1].rounds.single.questions.single.id, 'b');
  });

  testWidgets('questions are grouped and answers stay hidden until tapped', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: PastQuestionsScreen()));

    // Game headers, then round labels.
    expect(find.text('WEEKLY ZAKOVAT #6'), findsOneWidget);
    expect(find.text('WEEKLY ZAKOVAT #5'), findsOneWidget);
    expect(find.text('ROUND 1'), findsNWidgets(2));
    expect(find.text('ROUND 2'), findsNWidgets(2));

    // Questions visible, answers hidden.
    expect(find.text('Who wrote "Boburnoma"?'), findsOneWidget);
    expect(find.text('Zahiriddin Muhammad Babur'), findsNothing);
    expect(find.text('ANSWER'), findsNothing);

    // Tap to reveal the first answer only.
    await tester.tap(find.text('Who wrote "Boburnoma"?'));
    await tester.pumpAndSettle();
    expect(find.text('Zahiriddin Muhammad Babur'), findsOneWidget);
    expect(find.text('The Pacific Ocean'), findsNothing);

    // Hide it again.
    await tester.tap(find.text('Hide answer'));
    await tester.pumpAndSettle();
    expect(find.text('Zahiriddin Muhammad Babur'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('filters', () {
    Future<void> pumpScreen(
      WidgetTester tester, {
      String? gameId,
      double width = 360,
    }) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: PastQuestionsScreen(gameId: gameId)),
      );
    }

    testWidgets('search, game and date controls are shown', (tester) async {
      await pumpScreen(tester);

      expect(find.widgetWithText(TextField, 'Search questions'), findsOne);
      expect(find.text('Game · All'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Clear filters'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('controls hold their state and Clear filters resets them', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tester.enterText(find.byType(TextField), 'ocean');
      await tester.pump();
      expect(find.text('Clear filters'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('game-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly Zakovat #5').last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('game-filter')),
          matching: find.text('Weekly Zakovat #5'),
        ),
        findsOneWidget,
      );
      expect(find.text('ocean'), findsOneWidget);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Game · All'), findsOneWidget);
      expect(find.text('ocean'), findsNothing);
      expect(find.text('Clear filters'), findsNothing);
    });

    testWidgets('a gameId from the Game Page picks that game', (tester) async {
      await pumpScreen(tester, gameId: 'g4');

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('game-filter')),
          matching: find.text('Weekly Zakovat #6'),
        ),
        findsOneWidget,
      );
      expect(find.text('Game · All'), findsNothing);
      expect(find.text('Clear filters'), findsOneWidget);
    });

    testWidgets('Date opens the date range picker', (tester) async {
      // The picker's own header needs more room than a phone with the wide test
      // font.
      await pumpScreen(tester, width: 480);

      await tester.tap(find.text('Date'));
      await tester.pumpAndSettle();
      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      expect(find.text('Games played between'), findsOneWidget);
    });
  });
}
