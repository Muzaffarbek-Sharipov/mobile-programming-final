import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/game_details/game_details_screen.dart';
import 'package:zakovat_club/screens/game_page/game_page_screen.dart';
import 'package:zakovat_club/screens/home/home_screen.dart';
import 'package:zakovat_club/screens/past_questions/past_questions_screen.dart';
import 'package:zakovat_club/screens/profile/profile_screen.dart';
import 'package:zakovat_club/screens/team/team_screen.dart';

void main() {
  Future<void> pumpHome(WidgetTester tester, {String? studentId}) async {
    final container = ProviderContainer.test(
      overrides: [
        mockStoreProvider.overrideWithValue(
          MockStore.seeded(latency: Duration.zero),
        ),
      ],
    );
    if (studentId != null) {
      await container
          .read(authProvider.notifier)
          .signIn(studentId, Seed.password);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: HomeScreen(),
          onGenerateRoute: onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the live game, upcoming and past games', (tester) async {
    await pumpHome(tester, studentId: '240101');

    expect(find.text('NUU Zakovat Cup: Autumn Final'), findsOneWidget);
    expect(find.text('Round 2 in progress'), findsOneWidget);
    expect(find.text('UPCOMING GAMES'), findsOneWidget);
    expect(find.text('Weekly Zakovat #7'), findsOneWidget);
    expect(find.text('9 spots left'), findsOneWidget);
    expect(find.text('Freshers Cup'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Faculty Friendly'), 200);
    expect(find.text('PAST GAMES'), findsOneWidget);
  });

  testWidgets('captain sees REGISTERED on games of their team', (tester) async {
    await pumpHome(tester, studentId: '240101');

    // Bilimdonlar is in g1 and g2
    expect(find.text('REGISTERED'), findsNWidgets(2));
    expect(find.text('FULL'), findsNothing);
  });

  testWidgets('student without a team sees OPEN and FULL', (tester) async {
    await pumpHome(tester, studentId: '240118');

    expect(find.text('REGISTERED'), findsNothing);
    expect(find.text('OPEN'), findsOneWidget);
    expect(find.text('FULL'), findsOneWidget);
  });

  testWidgets('upcoming game opens Game Details', (tester) async {
    await pumpHome(tester, studentId: '240101');

    await tester.tap(find.text('Weekly Zakovat #7'));
    await tester.pumpAndSettle();

    expect(find.byType(GameDetailsScreen), findsOneWidget);
  });

  testWidgets('live game opens the Game Page', (tester) async {
    await pumpHome(tester, studentId: '240101');

    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();

    expect(find.byType(GamePageScreen), findsOneWidget);
  });

  testWidgets('bottom bar opens Team, Questions and Profile', (tester) async {
    await pumpHome(tester, studentId: '240101');

    expect(find.byType(NavigationBar), findsOneWidget);
    for (final (tab, screen) in [
      ('Team', TeamScreen),
      ('Questions', PastQuestionsScreen),
      ('Profile', ProfileScreen),
    ]) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget, reason: tab);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('filter chips show one status at a time', (tester) async {
    await pumpHome(tester, studentId: '240101');
    final chip = find.byType(ChoiceChip);
    expect(chip, findsNWidgets(4));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Live'));
    await tester.pumpAndSettle();
    expect(find.text('NUU Zakovat Cup: Autumn Final'), findsOneWidget);
    expect(find.text('Weekly Zakovat #7'), findsNothing);
    expect(find.text('PAST GAMES'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Zakovat #7'), findsOneWidget);
    expect(find.text('Round 2 in progress'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Finished'));
    await tester.pumpAndSettle();
    expect(find.text('Weekly Zakovat #6'), findsOneWidget);
    expect(find.text('UPCOMING GAMES'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    expect(find.text('Round 2 in progress'), findsOneWidget);
    expect(find.text('UPCOMING GAMES'), findsOneWidget);
  });
}
