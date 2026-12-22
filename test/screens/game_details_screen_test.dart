import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/game_details/game_details_screen.dart';
import 'package:zakovat_club/screens/team/team_screen.dart';

void main() {
  Future<ProviderContainer> pumpDetails(
    WidgetTester tester,
    String gameId, {
    required String? studentId,
  }) async {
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
        child: MaterialApp(
          home: GameDetailsScreen(gameId: gameId),
          onGenerateRoute: onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  final register = find.widgetWithText(FilledButton, 'Register');

  testWidgets('shows info rows, rules and registered teams', (tester) async {
    await pumpDetails(tester, 'g1', studentId: '240112');

    expect(find.text('Weekly Zakovat #7'), findsOneWidget);
    expect(find.text('OPEN'), findsOneWidget);
    expect(find.text('Main hall, room 101'), findsOneWidget);
    expect(find.text('3 / 12 teams registered'), findsOneWidget);
    expect(find.text('Registration closes'), findsOneWidget);
    expect(find.textContaining('One minute per question'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chaqmoq'), 200);
    expect(find.text('Bilimdonlar'), findsOneWidget);
    expect(find.text('Chaqmoq'), findsOneWidget);
  });

  testWidgets('captain confirms and the team is registered', (tester) async {
    final container = await pumpDetails(tester, 'g1', studentId: '240112');

    await tester.tap(register);
    await tester.pumpAndSettle();

    expect(find.text('Confirm registration'), findsWidgets);
    expect(find.text('NUU Owls'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('CAPTAIN'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Confirm registration'));
    await tester.pumpAndSettle();

    expect(find.text('You are in! NUU Owls is registered.'), findsOneWidget);
    expect(find.text('REGISTERED'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Registered'), findsOneWidget);
    final g1 = container
        .read(gamesProvider)
        .value!
        .firstWhere((g) => g.id == 'g1');
    expect(g1.isRegistered('t4'), isTrue);
  });

  testWidgets('cancel in the sheet does not register', (tester) async {
    final container = await pumpDetails(tester, 'g1', studentId: '240112');

    await tester.tap(register);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel'));
    await tester.pumpAndSettle();

    final g1 = container
        .read(gamesProvider)
        .value!
        .firstWhere((g) => g.id == 'g1');
    expect(g1.isRegistered('t4'), isFalse);
  });

  testWidgets('member who is not captain can not register', (tester) async {
    await pumpDetails(tester, 'g1', studentId: '240113');

    expect(
      find.text('Only the captain can register the team.'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(register).onPressed, isNull);
  });

  testWidgets('full game shows FULL and a disabled button', (tester) async {
    await pumpDetails(tester, 'g2', studentId: '240115');

    expect(find.text('FULL'), findsOneWidget);
    expect(find.textContaining('All 4 spots are taken'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Full'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('no team: dialog then the Team screen', (tester) async {
    await pumpDetails(tester, 'g1', studentId: '240118');

    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(find.text('You need a team'), findsOneWidget);

    await tester.tap(find.text('Go to Team'));
    await tester.pumpAndSettle();
    expect(find.byType(TeamScreen), findsOneWidget);
  });

  testWidgets('registered team sees "Starts in" and no deadline', (
    tester,
  ) async {
    await pumpDetails(tester, 'g1', studentId: '240101');

    expect(find.text('REGISTERED'), findsOneWidget);
    expect(find.textContaining('Starts in'), findsOneWidget);
    expect(find.text('Registration closes'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('full game has no deadline row', (tester) async {
    await pumpDetails(tester, 'g2', studentId: '240115');

    expect(find.text('Registration closes'), findsNothing);
  });

  testWidgets('signed out: "Log in to register"', (tester) async {
    await pumpDetails(tester, 'g1', studentId: null);

    expect(find.text('Log in to register.'), findsOneWidget);
    expect(tester.widget<FilledButton>(register).onPressed, isNull);
  });
}
