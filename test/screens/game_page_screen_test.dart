import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/game_page/final_results.dart';
import 'package:zakovat_club/screens/game_page/game_page_screen.dart';
import 'package:zakovat_club/screens/game_page/leaderboard_row.dart';

/// Opens the Game Page of [gameId] on the seed data, on a 360 x 800 phone.
/// Logs in as [studentId] first when given. Returns the provider container.
///
/// Score, round and end-game changes are coordinator only, so tests that
/// make them log in as the seed coordinator ([_coordinator]).
Future<ProviderContainer> _pumpGame(
  WidgetTester tester,
  String gameId, {
  String? studentId,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mockStoreProvider.overrideWithValue(
          MockStore.seeded(latency: Duration.zero),
        ),
      ],
      child: MaterialApp(
        onGenerateRoute: onGenerateRoute,
        home: GamePageScreen(gameId: gameId),
      ),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(GamePageScreen)),
  );
  if (studentId != null) {
    await container
        .read(authProvider.notifier)
        .signIn(studentId, Seed.password);
  }
  await tester.pumpAndSettle();
  return container;
}

/// Team ids of the leaderboard rows, top to bottom.
List<String> _rowOrder(WidgetTester tester) => [
  for (final row in tester.widgetList<LeaderboardRow>(
    find.byType(LeaderboardRow),
  ))
    row.entry.teamId,
];

const _coordinator = '100001';

void main() {
  group('live game', () {
    testWidgets('shows the real leaderboard of the seed game', (tester) async {
      await _pumpGame(tester, 'g3');

      final appBar = find.byType(AppBar);
      for (final text in [
        'Game Page',
        'NUU Zakovat Cup: Autumn Final',
        'LIVE',
      ]) {
        expect(
          find.descendant(of: appBar, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        find.text('Updates instantly as scores are entered'),
        findsOneWidget,
      );
      expect(find.text('Round 2 of 3'), findsOneWidget);
      for (final label in ['#', 'TEAM', 'R1', 'R2', 'R3', 'TOTAL']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }

      // Sorted by total, ties by name; one row per team keyed by its id.
      expect(_rowOrder(tester), ['t2', 't1', 't3', 't4', 't5']);
      final leader = find.byKey(const ValueKey('t2'));
      expect(
        find.descendant(of: leader, matching: find.text('Quiz Wizards')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: leader, matching: find.text('8')),
        findsOneWidget,
      );
      // Round 3 not played yet.
      expect(
        find.descendant(of: leader, matching: find.text('–')),
        findsOneWidget,
      );
      expect(find.byType(FinalPodium), findsNothing);
      expect(find.text('Practise these questions'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('own team is highlighted with a YOU badge', (tester) async {
      await _pumpGame(tester, 'g3', studentId: '240101'); // Bilimdonlar

      expect(find.text('YOU'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('t1')),
          matching: find.text('YOU'),
        ),
        findsOneWidget,
      );
      final mine = tester.widget<LeaderboardRow>(
        find.byKey(const ValueKey('t1')),
      );
      expect(mine.isMine, isTrue);
    });

    testWidgets('no YOU badge when signed out', (tester) async {
      await _pumpGame(tester, 'g3');
      expect(find.text('YOU'), findsNothing);
    });

    testWidgets('new scores re-sort the rows right away', (tester) async {
      final container = await _pumpGame(tester, 'g3', studentId: _coordinator);

      await container
          .read(gamesProvider.notifier)
          .updateScore('g3', 't5', 2, value: 10);
      await tester.pumpAndSettle();

      expect(_rowOrder(tester).first, 't5');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('t5')),
          matching: find.text('12'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('round banner follows the coordinator', (tester) async {
      final container = await _pumpGame(tester, 'g3', studentId: _coordinator);

      await container.read(gamesProvider.notifier).setRound('g3', 3);
      await tester.pumpAndSettle();

      expect(find.text('Round 3 of 3'), findsOneWidget);
    });

    testWidgets('Overall / Round tabs; a round tab ranks by that round', (
      tester,
    ) async {
      await _pumpGame(tester, 'g3', studentId: '240101'); // Bilimdonlar

      final tabs = find.byType(Tab);
      expect(
        [for (final t in tester.widgetList<Tab>(tabs)) t.text],
        ['Overall', 'Round 1', 'Round 2', 'Round 3'],
      );

      // Round 1: NUU Owls (4) shares 2nd with Bilimdonlar (4).
      await tester.tap(find.text('Round 1'));
      await tester.pumpAndSettle();
      expect(find.text('POINTS'), findsOneWidget);
      expect(find.text('R1'), findsNothing);
      expect(_rowOrder(tester), ['t2', 't1', 't4', 't3', 't5']);
      final ranks = [
        for (final row in tester.widgetList<LeaderboardRow>(
          find.byType(LeaderboardRow),
        ))
          row.entry.rank,
      ];
      expect(ranks, [1, 2, 2, 4, 5]);
      expect(
        tester.widget<LeaderboardRow>(find.byKey(const ValueKey('t1'))).isMine,
        isTrue,
      );

      // Round 3 has not started (the game is in round 2).
      // The tabs scroll; with the wide test font Round 3 starts off screen.
      await tester.ensureVisible(find.text('Round 3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Round 3'));
      await tester.pumpAndSettle();
      expect(find.text('Round 3 has not started yet'), findsOneWidget);
      expect(find.byType(LeaderboardRow), findsNothing);

      await tester.ensureVisible(find.text('Overall'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Overall'));
      await tester.pumpAndSettle();
      expect(find.text('TOTAL'), findsOneWidget);
      expect(_rowOrder(tester), ['t2', 't1', 't3', 't4', 't5']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rank change since the previous round under the place', (
      tester,
    ) async {
      final container = await _pumpGame(tester, 'g3', studentId: _coordinator);

      // Round 1 places: Quiz Wizards 1, Bilimdonlar 2, NUU Owls 2,
      // Chaqmoq 4, Mantiq 5. Now Chaqmoq is 3rd (▲1), NUU Owls 3rd (▼1).
      Finder changeOf(String teamId) => find.descendant(
        of: find.byKey(ValueKey(teamId)),
        matching: find.textContaining(RegExp('[▲▼]')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('t3')),
          matching: find.text('▲1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('t4')),
          matching: find.text('▼1'),
        ),
        findsOneWidget,
      );
      for (final id in ['t1', 't2', 't5']) {
        expect(changeOf(id), findsNothing, reason: id);
      }
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('up 1 place')), findsOneWidget);
      semantics.dispose();

      // Mantiq jumps from 5th to 1st.
      await container
          .read(gamesProvider.notifier)
          .updateScore('g3', 't5', 2, value: 10);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('t5')),
          matching: find.text('▲4'),
        ),
        findsOneWidget,
      );

      // Round tabs rank one round only: no arrows there.
      await tester.tap(find.text('Round 1'));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp('[▲▼]')), findsNothing);
    });

    testWidgets('no rank change on a finished game or in round 1', (
      tester,
    ) async {
      final container = await _pumpGame(tester, 'g4');
      expect(find.textContaining(RegExp('[▲▼]')), findsNothing);

      // Back to round 1 of the live game: nothing to compare with.
      await container
          .read(authProvider.notifier)
          .signIn(_coordinator, Seed.password);
      await container.read(gamesProvider.notifier).setRound('g3', 1);
      Navigator.of(tester.element(find.byType(GamePageScreen)))
          .pushNamed(AppRoutes.game, arguments: 'g3');
      await tester.pumpAndSettle();
      expect(find.text('Round 1 of 3'), findsWidgets);
      expect(find.textContaining(RegExp('[▲▼]')), findsNothing);
    });

    testWidgets('own team bar: place, gap to the next place and total', (
      tester,
    ) async {
      await _pumpGame(tester, 'g3', studentId: '240101'); // Bilimdonlar, 6

      final bar = find.byKey(const ValueKey('my-standing'));
      expect(bar, findsOneWidget);
      for (final text in [
        '2',
        'Your team is 2nd',
        '2 points behind 1st place',
        '6',
      ]) {
        expect(
          find.descendant(of: bar, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
    });

    testWidgets('own team bar follows new scores', (tester) async {
      final container = await _pumpGame(tester, 'g3', studentId: '240101');
      final bar = find.byKey(const ValueKey('my-standing'));

      // Scores are coordinator only: sign in as one for the change, then
      // back as the captain of Bilimdonlar.
      final auth = container.read(authProvider.notifier);
      await auth.signIn(_coordinator, Seed.password);
      await container
          .read(gamesProvider.notifier)
          .updateScore('g3', 't1', 2, value: 5);
      await auth.signIn('240101', Seed.password);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: bar, matching: find.text('Your team is 1st')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bar,
          matching: find.text('1 point ahead of 2nd place'),
        ),
        findsOneWidget,
      );
      expect(find.descendant(of: bar, matching: find.text('9')), findsOne);
    });

    testWidgets('no own team bar when signed out or not playing', (
      tester,
    ) async {
      await _pumpGame(tester, 'g3');
      expect(find.byKey(const ValueKey('my-standing')), findsNothing);
    });

    testWidgets('6 round tabs and the bar fit on a 320 dp phone', (
      tester,
    ) async {
      final container = await _pumpGame(tester, 'g1', studentId: _coordinator);
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();

      // g1 is upcoming: no tabs and no bar until it starts.
      expect(find.byType(TabBar), findsNothing);

      await container
          .read(gamesProvider.notifier)
          .updateGame(
            container
                .read(gamesProvider)
                .value!
                .firstWhere((g) => g.id == 'g1')
                .copyWith(roundCount: 6),
          );
      // Only one game can be live at a time.
      await container.read(gamesProvider.notifier).endGame('g3');
      await tester.pumpAndSettle();
      await container.read(gamesProvider.notifier).startGame('g1');
      await container
          .read(authProvider.notifier)
          .signIn('240101', Seed.password);
      await tester.pumpAndSettle();

      expect(find.byType(Tab), findsNWidgets(7));
      expect(find.byKey(const ValueKey('my-standing')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('finished game', () {
    testWidgets('shows final results with medals for the top 3', (
      tester,
    ) async {
      await _pumpGame(tester, 'g4', studentId: '240112'); // NUU Owls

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
      expect(
        find.text('Updates instantly as scores are entered'),
        findsNothing,
      );

      // Bilimdonlar and Quiz Wizards tie on 9 and both get gold.
      for (final (team, medal) in [('t1', '🥇'), ('t2', '🥇'), ('t4', '🥉')]) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('podium-$team')),
            matching: find.text(medal),
          ),
          findsOneWidget,
          reason: team,
        );
      }
      // Own team on the podium gets the badge there.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('podium-t4')),
          matching: find.text('YOU'),
        ),
        findsOneWidget,
      );

      // 4th place is a normal row below.
      expect(_rowOrder(tester), ['t3']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Practise these questions" opens Past Questions', (
      tester,
    ) async {
      await _pumpGame(tester, 'g4');

      await tester.tap(find.text('Practise these questions'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Past Questions'), findsOneWidget);
    });

    testWidgets('a game that ends switches to final results', (tester) async {
      final container = await _pumpGame(tester, 'g3', studentId: _coordinator);
      expect(find.byType(FinalPodium), findsNothing);

      await container.read(gamesProvider.notifier).endGame('g3');
      await tester.pumpAndSettle();

      expect(find.byType(FinalPodium), findsOneWidget);
      expect(find.text('Practise these questions'), findsOneWidget);
    });
  });

  testWidgets('unknown game says so', (tester) async {
    await _pumpGame(tester, 'nope');

    expect(find.text('Game not found'), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Game Page'), findsOneWidget);
  });

  testWidgets('10 teams x 6 rounds fit on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              const LeaderboardHeader(roundCount: 6),
              for (var i = 1; i <= 10; i++)
                LeaderboardRow(
                  key: ValueKey('t$i'),
                  entry: LeaderboardEntry(
                    teamId: 't$i',
                    teamName: 'Team number $i',
                    rounds: const [6, 5, 4, 6, 5, 4],
                    total: 30,
                    rank: i,
                  ),
                  roundCount: 6,
                  isMine: i == 3,
                ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(LeaderboardRow), findsNWidgets(10));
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
                isMine: true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('120'), findsOneWidget);
    expect(find.text('YOU'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
