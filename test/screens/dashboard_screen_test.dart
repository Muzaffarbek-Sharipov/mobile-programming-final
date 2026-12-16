import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/screens/dashboard/dashboard_screen.dart';
import 'package:zakovat_club/screens/game_control/game_control_screen.dart';

import 'coordinator_harness.dart';

void main() {
  testWidgets('three tabs show the seed games by status', (tester) async {
    await pumpAsCoordinator(tester, const DashboardScreen());

    // Upcoming: g1 open (3 / 12), g2 full (4 / 4).
    expect(find.text('Weekly Zakovat #7'), findsOneWidget);
    expect(find.text('3 / 12'), findsOneWidget);
    expect(find.text('REGISTRATION OPEN'), findsOneWidget);
    expect(find.text('Freshers Cup'), findsOneWidget);
    expect(find.text('FULL'), findsOneWidget);

    // Live: g3 in round 2 of 3, Quiz Wizards lead with 8.
    await tester.tap(find.text('Live'));
    await tester.pumpAndSettle();
    expect(find.text('NUU Zakovat Cup: Autumn Final'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Quiz Wizards'), findsOneWidget);

    // Finished: newest first, g6 has no questions.
    await tester.tap(find.text('Finished'));
    await tester.pumpAndSettle();
    final titles = [
      for (final t in ['Weekly Zakovat #6', 'Weekly Zakovat #5'])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(titles[0], lessThan(titles[1]));
    // #6 ends in a tie, both winners are shown.
    expect(find.text('Bilimdonlar, Quiz Wizards'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('NO QUESTIONS'), findsOneWidget);
  });

  testWidgets('tapping a game opens its Game Control', (tester) async {
    await pumpAsCoordinator(tester, const DashboardScreen());

    await tester.tap(find.text('Weekly Zakovat #7'));
    await tester.pumpAndSettle();

    final screen = tester.widget<GameControlScreen>(
      find.byType(GameControlScreen),
    );
    expect(screen.gameId, 'g1');
    expect(find.text('Registered teams'), findsOneWidget);
    expect(find.text('Bilimdonlar'), findsOneWidget);
  });

  testWidgets('the ⋮ button opens the Manage game sheet', (tester) async {
    await pumpAsCoordinator(tester, const DashboardScreen());

    await tester.tap(find.byTooltip('Manage game').first);
    await tester.pumpAndSettle();

    expect(find.text('Edit game'), findsOneWidget);
    expect(find.text('3 / 12'), findsWidgets);
    expect(find.text('4 added · hidden from students'), findsOneWidget);
  });

  testWidgets('New game opens the Create Game form', (tester) async {
    await pumpAsCoordinator(tester, const DashboardScreen());

    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();

    expect(find.text('Publish game'), findsOneWidget);
  });
}
