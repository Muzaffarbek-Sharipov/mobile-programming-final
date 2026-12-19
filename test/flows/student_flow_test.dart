import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/auth/auth_screen.dart';
import 'package:zakovat_club/screens/game_details/game_details_screen.dart';
import 'package:zakovat_club/screens/game_page/game_page_screen.dart';
import 'package:zakovat_club/screens/home/home_screen.dart';
import 'package:zakovat_club/screens/past_questions/past_questions_screen.dart';
import 'package:zakovat_club/screens/profile/profile_screen.dart';
import 'package:zakovat_club/screens/team/team_screen.dart';

// The whole student side of the app, the way the demo goes: the real
// ZakovatApp on a phone-sized screen, only the mock store has no delay.
void main() {
  late MockStore store;

  Future<void> startApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532); // 390 x 844
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    store = MockStore.seeded(latency: Duration.zero);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mockStoreProvider.overrideWithValue(store)],
        child: const ZakovatApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  // lists only build what's on screen, so scroll until it shows up
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final list = find.byType(Scrollable);
    for (final dy in [300.0, -300.0]) {
      for (var i = 0; i < 10 && finder.evaluate().isEmpty; i++) {
        if (list.evaluate().isEmpty) return;
        await tester.drag(list.first, Offset(0, dy));
        await tester.pumpAndSettle();
      }
    }
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    final field = find.widgetWithText(TextFormField, label);
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await tester.pump();
  }

  Future<void> logIn(WidgetTester tester, String studentId) async {
    await type(tester, 'Student ID', studentId);
    await type(tester, 'Password', Seed.password);
    await tap(tester, find.widgetWithText(FilledButton, 'Log in'));
  }

  Future<void> back(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('new student: sign up, team, register, live game, questions, '
      'profile, log out', (tester) async {
    await startApp(tester);
    expect(find.byType(AuthScreen), findsOneWidget);

    // sign up
    await tap(tester, find.text('Sign up'));
    await type(tester, 'Full name', 'Dilnoza Saidova');
    await tap(
      tester,
      find.widgetWithText(DropdownButtonFormField<String>, 'Faculty'),
    );
    await tap(tester, find.text('Computer Science').last);
    await type(tester, 'Student ID', '240555');
    await type(tester, 'Telegram', '@dilnoza_s');
    await type(tester, 'Password', 'secret12');
    await tap(tester, find.widgetWithText(FilledButton, 'Create account'));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // upcoming game → details → register without a team
    await tap(tester, find.text('Weekly Zakovat #7'));
    expect(find.byType(GameDetailsScreen), findsOneWidget);
    expect(find.text('3 / 12 teams registered'), findsOneWidget);

    await tap(tester, find.widgetWithText(FilledButton, 'Register'));
    expect(find.text('You need a team'), findsOneWidget);
    await tap(tester, find.text('Go to Team'));
    expect(find.byType(TeamScreen), findsOneWidget);

    // make a team with one invite, it comes back to registration
    await type(tester, 'Team name', 'Yangi Avlod');
    await tester.enterText(
      find.widgetWithText(TextField, "Teammate's student ID"),
      '240118',
    );
    await tap(tester, find.byTooltip('Add teammate'));
    expect(find.text('Gulnora Xolmatova · 240118'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Create team'));

    expect(find.byType(TeamScreen), findsNothing);
    expect(find.text('Yangi Avlod'), findsWidgets);
    await tap(
      tester,
      find.widgetWithText(FilledButton, 'Confirm registration'),
    );

    expect(find.text('You are in! Yangi Avlod is registered.'), findsOneWidget);
    expect(find.text('4 / 12 teams registered'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Registered'), findsOneWidget);
    final g1 = store.games['g1']!;
    expect(g1.registeredTeamIds, hasLength(4));

    // home marks the game as registered
    await back(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('REGISTERED'), findsWidgets);

    // follow the live game
    await tap(tester, find.widgetWithText(FilledButton, 'Leaderboard'));
    expect(find.byType(GamePageScreen), findsOneWidget);
    expect(find.text('Bilimdonlar'), findsWidgets);
    await back(tester);

    // past questions from the bottom bar
    await tap(tester, find.text('Questions'));
    expect(find.byType(PastQuestionsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await back(tester);

    // team tab shows the new team with the invite still pending
    await tap(tester, find.text('Team'));
    expect(find.text('Yangi Avlod'), findsOneWidget);
    expect(find.text('Dilnoza Saidova (you)'), findsOneWidget);
    expect(find.text('Gulnora Xolmatova'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);
    await back(tester);

    // profile → log out
    await tap(tester, find.text('Profile'));
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Dilnoza Saidova'), findsOneWidget);
    expect(find.text('@dilnoza_s'), findsOneWidget);
    expect(find.text('Yangi Avlod'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Log out'));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    // the invited student logs in and joins
    await logIn(tester, '240118');
    expect(find.byType(HomeScreen), findsOneWidget);
    await tap(tester, find.text('Team'));
    expect(find.text('Yangi Avlod'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Accept'));
    expect(find.text('You joined Yangi Avlod'), findsOneWidget);
    expect(find.text('2 of 6 players'), findsOneWidget);
    expect(find.text('Gulnora Xolmatova (you)'), findsOneWidget);

    // a member sees the game as registered, not a Register button
    await back(tester);
    await tap(tester, find.text('Weekly Zakovat #7'));
    expect(find.widgetWithText(FilledButton, 'Registered'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving a registered one-player team frees its spot', (
    tester,
  ) async {
    await startApp(tester);
    await logIn(tester, '240118'); // no team
    await tap(tester, find.text('Weekly Zakovat #7'));
    await tap(tester, find.widgetWithText(FilledButton, 'Register'));
    await tap(tester, find.text('Go to Team'));
    await type(tester, 'Team name', 'Solo');
    await tap(tester, find.widgetWithText(FilledButton, 'Create team'));
    await tap(
      tester,
      find.widgetWithText(FilledButton, 'Confirm registration'),
    );
    expect(find.text('4 / 12 teams registered'), findsOneWidget);
    await back(tester);

    await tap(tester, find.text('Team'));
    await tap(tester, find.widgetWithText(FilledButton, 'Leave team'));
    expect(
      find.text(
        "You're the last player, so the team will be deleted. Its "
        'registration for Weekly Zakovat #7 will be cancelled.',
      ),
      findsOneWidget,
    );
    await tap(tester, find.widgetWithText(FilledButton, 'Leave').last);
    await back(tester);

    await tap(tester, find.text('Weekly Zakovat #7'));
    expect(find.text('3 / 12 teams registered'), findsOneWidget);
    expect(find.text('Unknown team'), findsNothing);
  });

  testWidgets('member of a team gets the captain hint', (tester) async {
    await startApp(tester);
    // 240113 is a member (not captain) of NUU Owls, not registered for g1
    await logIn(tester, '240113');
    await tap(tester, find.text('Weekly Zakovat #7'));

    expect(
      find.text('Only the captain can register the team.'),
      findsOneWidget,
    );
  });

  testWidgets('captain registers an existing team in one tap', (tester) async {
    await startApp(tester);
    await logIn(tester, '240112'); // captain of NUU Owls
    await tap(tester, find.text('Weekly Zakovat #7'));
    await tap(tester, find.widgetWithText(FilledButton, 'Register'));
    await tap(
      tester,
      find.widgetWithText(FilledButton, 'Confirm registration'),
    );

    expect(find.widgetWithText(FilledButton, 'Registered'), findsOneWidget);
  });

  testWidgets('full and finished games', (tester) async {
    await startApp(tester);
    await logIn(tester, '240115'); // Mantiq, not in the Freshers Cup

    await tap(tester, find.text('Freshers Cup'));
    expect(find.text('Full'), findsWidgets);
    await back(tester);

    await tap(tester, find.text('Weekly Zakovat #6'));
    expect(find.byType(GamePageScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('log in with a wrong password stays on Auth', (tester) async {
    await startApp(tester);
    await type(tester, 'Student ID', '240101');
    await type(tester, 'Password', 'wrongpass');
    await tap(tester, find.widgetWithText(FilledButton, 'Log in'));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });
}
