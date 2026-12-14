import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/game_form/game_form_sheet.dart';

void main() {
  late ProviderContainer container;
  bool? result;

  Future<void> open(
    WidgetTester tester, {
    String studentId = '100001',
    String? gameId,
  }) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    container = ProviderContainer.test(
      overrides: [
        mockStoreProvider.overrideWithValue(
          MockStore.seeded(latency: Duration.zero),
        ),
      ],
    );
    container.listen(gamesProvider, (_, _) {});
    await container
        .read(authProvider.notifier)
        .signIn(studentId, Seed.password);
    result = null;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    result = await GameFormSheet.show(context, gameId: gameId),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  List<Game> games() => container.read(gamesProvider).value!;

  testWidgets('create a game with the defaults', (tester) async {
    await open(tester);
    expect(find.text('New game'), findsOneWidget);

    await tester.enterText(field('Title'), 'Winter Cup');
    await tester.enterText(field('Place'), 'Room 204');
    await tester.tap(find.text('Publish game'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    final created = games().firstWhere((g) => g.title == 'Winter Cup');
    expect(created.place, 'Room 204');
    expect(created.teamLimit, 12);
    expect(created.roundCount, 3);
    expect(created.status, GameStatus.upcoming);
    expect(created.regDeadline.isBefore(created.startTime), isTrue);
  });

  testWidgets('shows an error under each bad field', (tester) async {
    await open(tester);

    await tester.enterText(field('Team limit'), '1');
    await tester.enterText(field('Rounds'), '0');
    await tester.tap(find.text('Publish game'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a title'), findsOneWidget);
    expect(find.text('Enter a place'), findsOneWidget);
    expect(find.text('Between 2 and 50'), findsOneWidget);
    expect(find.text('Between 1 and 10'), findsOneWidget);
    expect(result, isNull, reason: 'sheet is still open');
    expect(games(), hasLength(6));
  });

  testWidgets('edit is prefilled and keeps registrations', (tester) async {
    await open(tester, gameId: 'g1');
    expect(find.text('Edit game'), findsOneWidget);
    expect(find.text('Weekly Zakovat #7'), findsOneWidget);

    await tester.enterText(field('Team limit'), '2');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('3 teams already registered'), findsOneWidget);

    await tester.enterText(field('Team limit'), '10');
    await tester.enterText(field('Title'), 'Weekly Zakovat #7 (moved)');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    final g1 = games().firstWhere((g) => g.id == 'g1');
    expect(g1.title, 'Weekly Zakovat #7 (moved)');
    expect(g1.teamLimit, 10);
    expect(g1.registeredTeamIds, hasLength(3));
  });

  testWidgets('a live game has its dates and rounds locked', (tester) async {
    await open(tester, gameId: 'g3');

    expect(
      find.text('The game has started, so dates and rounds are locked.'),
      findsOneWidget,
    );
    final rounds = tester.widget<TextField>(
      find.descendant(of: field('Rounds'), matching: find.byType(TextField)),
    );
    expect(rounds.enabled, isFalse);

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('errors from the rules show in the sheet', (tester) async {
    await open(tester, studentId: '240101');

    await tester.enterText(field('Title'), 'Not allowed');
    await tester.enterText(field('Place'), 'Anywhere');
    await tester.tap(find.text('Publish game'));
    await tester.pumpAndSettle();

    expect(find.text('Only coordinators can do this'), findsOneWidget);
    expect(result, isNull);
  });

  testWidgets('cancel pops false', (tester) async {
    await open(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('start opens the date and then the time picker', (tester) async {
    await open(tester);

    await tester.tap(find.byKey(const ValueKey('start')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsNothing);
    expect(find.text('New game'), findsOneWidget);
  });
}
