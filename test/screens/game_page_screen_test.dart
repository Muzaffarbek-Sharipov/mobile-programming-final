import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/screens/game_page/final_results.dart';
import 'package:zakovat_club/screens/game_page/game_page_screen.dart';
import 'package:zakovat_club/screens/game_page/leaderboard_row.dart';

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

  testWidgets('leaderboard shows 10 teams x 6 rounds on a small phone', (
    tester,
  ) async {
    // 360 x 800 dp, a common small Android screen. Any overflow fails the test.
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: GamePageScreen(gameId: 'g1')),
    );

    // Header row with every round.
    for (final label in ['#', 'TEAM', 'R1', 'R2', 'R3', 'R4', 'R5', 'R6']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('TOTAL'), findsOneWidget);

    // One row per team, keyed by team id.
    expect(find.byType(LeaderboardRow), findsNWidgets(10));
    for (var i = 1; i <= 10; i++) {
      expect(find.byKey(ValueKey('t$i')), findsOneWidget);
    }

    // Leader first; rounds not played yet show a dash.
    final first = find.byKey(const ValueKey('t1'));
    expect(
      find.descendant(of: first, matching: find.text('Bilimdonlar')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: first, matching: find.text('15')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: first, matching: find.text('–')),
      findsNWidgets(3),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long team name is cut, not overflowed', (tester) async {
    tester.view.physicalSize = const Size(320, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LeaderboardHeader(roundCount: 6),
              LeaderboardRow(
                entry: LeaderboardEntry(
                  teamId: 't1',
                  teamName: 'A very long team name that does not fit',
                  rounds: [10, 10, 10, 10, 10, 10],
                  total: 120,
                  rank: 10,
                ),
                roundCount: 6,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('120'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('finished game', () {
    Future<void> pumpFinished(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: GamePageScreen(gameId: 'g4')),
      );
    }

    testWidgets('looks different from the live game', (tester) async {
      await pumpFinished(tester);

      final appBar = find.byType(AppBar);
      expect(
        find.descendant(of: appBar, matching: find.text('Final results')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: appBar, matching: find.text('FINISHED')),
        findsOneWidget,
      );
      expect(find.text('FINAL RESULTS'), findsOneWidget);

      // No live banner.
      expect(
        find.text('Updates instantly as scores are entered'),
        findsNothing,
      );
      expect(find.textContaining('Round 6 of'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('top 3 get medals on the podium', (tester) async {
      await pumpFinished(tester);

      for (final (team, medal) in [('t2', '🥇'), ('t1', '🥈'), ('t4', '🥉')]) {
        final place = find.byKey(ValueKey('podium-$team'));
        expect(
          find.descendant(of: place, matching: find.text(medal)),
          findsOneWidget,
          reason: team,
        );
      }
      expect(find.text('Quiz Wizards'), findsOneWidget);
      expect(find.text('31 pts'), findsOneWidget);

      // The rest are rows below; Chaqmoq ties for 3rd and gets 🥉 too.
      final chaqmoq = find.byKey(const ValueKey('t3'));
      expect(
        find.descendant(of: chaqmoq, matching: find.text('🥉')),
        findsOneWidget,
      );
      final mantiq = find.byKey(const ValueKey('t5'));
      expect(
        find.descendant(of: mantiq, matching: find.text('5')),
        findsOneWidget,
      );
    });

    testWidgets('"Practise these questions" button', (tester) async {
      await pumpFinished(tester);

      // The note is under the leaderboard.
      final note = find.text(
        'Questions and answers from this game are now in Past Questions.',
      );
      await tester.scrollUntilVisible(note, 200);
      expect(note, findsOneWidget);

      await tester.tap(find.text('Practise these questions'));
      await tester.pump();
      expect(find.text('Practice is coming soon'), findsOneWidget);
    });

    testWidgets('live game has no podium or practise button', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: GamePageScreen(gameId: 'g1')),
      );

      expect(find.byType(FinalPodium), findsNothing);
      expect(find.text('Practise these questions'), findsNothing);
    });
  });
}
