import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/screens/dashboard/dashboard_screen.dart';

Widget _app() => const MaterialApp(
  home: DashboardScreen(),
  onGenerateRoute: onGenerateRoute,
);

void main() {
  testWidgets('shows three tabs with games and registrations', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Finished'), findsOneWidget);

    expect(find.text('Winter Cup: Round of 16'), findsOneWidget);
    expect(find.text('6 / 20'), findsOneWidget);
    expect(find.text('FULL'), findsOneWidget);

    await tester.tap(find.text('Live'));
    await tester.pumpAndSettle();
    expect(find.text('NUU Zakovat Cup: Autumn Final'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Quiz Wizards'), findsOneWidget); // leader

    await tester.tap(find.text('Finished'));
    await tester.pumpAndSettle();
    expect(find.text('November Open'), findsOneWidget);
    expect(find.text('Chaqmoq'), findsOneWidget); // winner
    expect(find.text('NO QUESTIONS'), findsOneWidget);
  });

  testWidgets('the ⋮ button opens the Manage game sheet', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.byTooltip('Manage game').first);
    await tester.pumpAndSettle();

    expect(find.text('Edit game'), findsOneWidget);
    expect(find.text('Delete game'), findsOneWidget);
  });

  testWidgets('tapping a game opens Game Control', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.text('Winter Cup: Round of 16'));
    await tester.pumpAndSettle();

    expect(find.text('Registered teams'), findsOneWidget);
    expect(find.text('Bilimdonlar'), findsOneWidget);
  });
}
