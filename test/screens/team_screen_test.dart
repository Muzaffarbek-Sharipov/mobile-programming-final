import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/team/team_screen.dart';

// 240118 has no team in the seed data
const noTeamStudent = '240118';

void main() {
  Future<ProviderContainer> signedIn(String studentId) async {
    final container = ProviderContainer.test(
      overrides: [
        mockStoreProvider.overrideWithValue(
          MockStore.seeded(latency: Duration.zero),
        ),
      ],
    );
    await container
        .read(authProvider.notifier)
        .signIn(studentId, Seed.password);
    return container;
  }

  Future<void> pumpTeam(WidgetTester tester, ProviderContainer c) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: TeamScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  final idField = find.widgetWithText(TextField, "Teammate's student ID");

  Future<void> addId(WidgetTester tester, String id) async {
    await tester.enterText(idField, id);
    await tester.tap(find.byTooltip('Add teammate'));
    await tester.pumpAndSettle();
  }

  testWidgets('student without a team sees the create form', (tester) async {
    await pumpTeam(tester, await signedIn(noTeamStudent));

    expect(find.text("You're not in a team yet"), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Team name'), findsOneWidget);
    expect(idField, findsOneWidget);
    expect(find.text('Players: 1 / 6 (you + invites)'), findsOneWidget);
  });

  testWidgets('added IDs show as chips and can be removed', (tester) async {
    await pumpTeam(tester, await signedIn(noTeamStudent));

    await addId(tester, '240119');
    await addId(tester, '240120');
    expect(find.widgetWithText(InputChip, '240119'), findsOneWidget);
    expect(find.widgetWithText(InputChip, '240120'), findsOneWidget);
    expect(find.text('Players: 3 / 6 (you + invites)'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(InputChip, '240119'),
        matching: find.byTooltip('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, '240119'), findsNothing);
  });

  testWidgets('rejects bad IDs, duplicates and yourself', (tester) async {
    await pumpTeam(tester, await signedIn(noTeamStudent));

    await addId(tester, '123');
    expect(find.text('Student ID is 6 digits'), findsOneWidget);

    await addId(tester, '240119');
    await addId(tester, '240119');
    expect(find.text('Already added'), findsOneWidget);

    await addId(tester, noTeamStudent);
    expect(find.text("That's you, you're in the team already"), findsOneWidget);
    expect(find.byType(InputChip), findsOneWidget);
  });

  testWidgets('stops at the max team size', (tester) async {
    await pumpTeam(tester, await signedIn(noTeamStudent));

    for (final id in ['240115', '240116', '240117', '240119', '240120']) {
      await addId(tester, id);
    }
    await addId(tester, '240114');

    expect(find.byType(InputChip), findsNWidgets(5));
    expect(find.text('A team has at most 6 players'), findsOneWidget);
  });

  testWidgets('creating a team shows it on the screen', (tester) async {
    await pumpTeam(tester, await signedIn(noTeamStudent));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Team name'),
      'Night Owls',
    );
    await addId(tester, '240119');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Night Owls'), findsOneWidget);
    expect(find.text('1 members · 1 invited'), findsOneWidget);
  });

  testWidgets('team name is required', (tester) async {
    await pumpTeam(tester, await signedIn(noTeamStudent));

    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Enter a team name'), findsOneWidget);
  });

  testWidgets('from registration the new team is popped back', (tester) async {
    final container = await signedIn(noTeamStudent);
    Object? result;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await Navigator.push(
                  context,
                  MaterialPageRoute<Team>(
                    builder: (_) => const TeamScreen(fromRegistration: true),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('You need a team to register'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Team name'),
      'Night Owls',
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(result, isA<Team>());
    expect((result as Team).name, 'Night Owls');
    expect(find.text('open'), findsOneWidget);
  });
}
