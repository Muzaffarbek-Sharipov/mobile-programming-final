import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/providers/providers.dart';

/// The coordinator flow from the issue (#80), end to end through the real
/// screens, on one phone with the seed data:
///
/// coordinator creates a game → two captains register their teams →
/// coordinator adds a question, ends the game that is live, starts the new
/// one, scores three rounds and ends it → a student sees the final results
/// and the question in Past Questions.
///
/// Logins: coordinator 100001, captains 240101 (Bilimdonlar) and 240105
/// (Quiz Wizards), all with the seed password.
void main() {
  testWidgets('coordinator runs a whole game', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer.test(
      overrides: [
        mockStoreProvider.overrideWithValue(
          MockStore.seeded(latency: Duration.zero),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          initialRoute: AppRoutes.auth,
          onGenerateRoute: onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();

    Game game(String title) => container
        .read(gamesProvider)
        .value!
        .firstWhere((g) => g.title == title);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder button(String label) =>
        find.widgetWithText(FilledButton, label).last;

    Finder dialogButton(String label) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, label),
    );

    Future<void> logIn(String studentId) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Student ID'),
        studentId,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        Seed.password,
      );
      await tap(button('Log in'));
    }

    Future<void> logOut(String navLabel) async {
      await tap(find.text(navLabel).last);
      await tap(find.text('Log out'));
      expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    }

    Future<void> registerTeam(String studentId, String teamName) async {
      await logIn(studentId);
      expect(find.text('Games'), findsOneWidget); // Home
      await tester.scrollUntilVisible(
        find.text('E2E Cup'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(find.text('E2E Cup'));
      await tap(button('Register'));
      await tap(button('Confirm registration'));
      expect(find.text('You are in! $teamName is registered.'), findsOneWidget);
      // Back to Home, then out.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await logOut('Profile');
    }

    // 1. Coordinator creates the game.
    await logIn('100001');
    expect(find.text('Dashboard'), findsOneWidget);
    await tap(find.text('New game'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'E2E Cup',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Place'),
      'Room 5',
    );
    await tap(button('Publish game'));
    expect(find.text('Game published'), findsOneWidget);
    expect(find.text('E2E Cup'), findsOneWidget);
    expect(game('E2E Cup').status, GameStatus.upcoming);
    await logOut('Account');

    // 2. Two captains register their teams.
    await registerTeam('240101', 'Bilimdonlar');
    await registerTeam('240105', 'Quiz Wizards');
    expect(game('E2E Cup').registeredTeamIds, ['t1', 't2']);

    // 3. Coordinator sees them and adds a question.
    await logIn('100001');
    expect(find.text('2 / 12'), findsOneWidget);
    await tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('E2E Cup'),
          matching: find.byType(Card),
        ),
        matching: find.text('Questions'),
      ),
    );
    await tap(find.text('Add question'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Type the question'),
      'What is the capital of Uzbekistan?',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Correct answer'),
      'Tashkent',
    );
    await tap(button('Save'));
    expect(find.text('Question added'), findsOneWidget);

    // 4. Only one game can be live: end the seed's live game first.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(find.text('Live'));
    await tap(find.text('End game'));
    await tap(dialogButton('End game'));
    expect(game('NUU Zakovat Cup: Autumn Final').status, GameStatus.finished);

    // 5. Start the new game.
    await tap(find.text('Upcoming'));
    await tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('E2E Cup'),
          matching: find.byType(Card),
        ),
        matching: find.text('Start'),
      ),
    );
    expect(find.text('PRE-START CHECKLIST'), findsOneWidget);
    await tap(button('Start game'));
    await tap(dialogButton('Start game'));
    expect(game('E2E Cup').status, GameStatus.live);
    expect(game('E2E Cup').currentRound, 1);

    // 6. Score three rounds.
    Finder plus(String team) => find.descendant(
      of: find.ancestor(of: find.text(team), matching: find.byType(Row)).first,
      matching: find.byTooltip('Plus'),
    );
    for (var round = 1; round <= 3; round++) {
      await tap(plus('Bilimdonlar'));
      await tap(plus('Bilimdonlar'));
      await tap(plus('Quiz Wizards'));
      if (round < 3) {
        await tap(button('Next round'));
        await tap(dialogButton('Start'));
        expect(game('E2E Cup').currentRound, round + 1);
      }
    }
    expect(game('E2E Cup').scores, {
      't1': [2, 2, 2],
      't2': [1, 1, 1],
    });
    final board = container.read(leaderboardProvider(game('E2E Cup').id));
    expect(board.first.teamName, 'Bilimdonlar');
    expect(board.first.total, 6);

    // 7. End it.
    await tap(button('End game'));
    await tap(dialogButton('End game'));
    expect(game('E2E Cup').status, GameStatus.finished);
    expect(find.text('FINISHED'), findsOneWidget);
    expect(find.byTooltip('Plus'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await logOut('Account');

    // 8. A student sees the final results...
    await logIn('240105');
    await tester.scrollUntilVisible(
      find.text('E2E Cup'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Finished games on Home open the Game Page straight away, with the
    // final results.
    await tap(find.text('E2E Cup'));
    expect(find.text('Final results'), findsWidgets);
    expect(find.textContaining('Bilimdonlar'), findsWidgets);

    // ...and the question is published to students now that the game is
    // over. (The Past Questions screen still shows sample data until #66.)
    final visible = container.read(questionsProvider).value!;
    expect(
      visible.where((q) => q.text == 'What is the capital of Uzbekistan?'),
      hasLength(1),
    );
  });
}
