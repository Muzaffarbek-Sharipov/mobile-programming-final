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

Finder chip(String studentId) => find.ancestor(
  of: find.textContaining(studentId),
  matching: find.byType(InputChip),
);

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
    // tall screen so the whole member list and buttons are built
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
    expect(chip('240119'), findsOneWidget);
    expect(chip('240120'), findsOneWidget);
    expect(find.text('Players: 3 / 6 (you + invites)'), findsOneWidget);

    await tester.tap(
      find.descendant(of: chip('240119'), matching: find.byTooltip('Delete')),
    );
    await tester.pumpAndSettle();
    expect(chip('240119'), findsNothing);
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

  testWidgets('rejects unknown IDs and players already in a team', (
    tester,
  ) async {
    await pumpTeam(tester, await signedIn(noTeamStudent));

    await addId(tester, '999999');
    expect(find.text('No student with ID 999999'), findsOneWidget);

    await addId(tester, '240102');
    expect(find.text('Jasur Aliyev is already in a team'), findsOneWidget);

    await addId(tester, '100001');
    expect(find.text("Coordinators can't join teams"), findsOneWidget);
    expect(find.byType(InputChip), findsNothing);
  });

  testWidgets('stops at the max team size', (tester) async {
    final container = await signedIn(noTeamStudent);
    // the seed only has a few free students, add some more
    final store = container.read(mockStoreProvider);
    for (final n in [21, 22, 23]) {
      store.users['x$n'] = AppUser(
        id: 'x$n',
        name: 'Extra $n',
        faculty: 'Physics',
        studentId: '2401$n',
        contact: '@extra_$n',
      );
    }
    await pumpTeam(tester, container);

    for (final id in ['240117', '240119', '240120', '240121', '240122']) {
      await addId(tester, id);
    }
    await addId(tester, '240123');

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
    expect(find.text('1 of 6 players · 1 pending'), findsOneWidget);
    expect(find.text('Gulnora Xolmatova (you)'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);
  });

  testWidgets('captain sees members with Captain and Accepted', (tester) async {
    await pumpTeam(tester, await signedIn('240101'));

    expect(find.text('Bilimdonlar'), findsOneWidget);
    expect(find.text('4 of 6 players'), findsOneWidget);
    expect(find.text('Aziza Karimova (you)'), findsOneWidget);
    expect(find.text('Jasur Aliyev'), findsOneWidget);
    expect(find.text('CAPTAIN'), findsOneWidget);
    expect(find.text('ACCEPTED'), findsNWidgets(3));
    expect(find.text('PENDING'), findsNothing);
  });

  testWidgets('invited players show as Pending', (tester) async {
    await pumpTeam(tester, await signedIn('240115'));

    expect(find.text('Mantiq'), findsOneWidget);
    expect(find.text('2 of 6 players · 1 pending'), findsOneWidget);
    expect(find.text('Akmal Rustamov'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);
  });

  group('invite card', () {
    // 240117 is invited to Mantiq in the seed data
    const invited = '240117';

    testWidgets('accepting from registration pops the joined team', (
      tester,
    ) async {
      final container = await signedIn(invited);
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

      await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
      await tester.pumpAndSettle();

      final team = result as Team;
      expect(team.name, 'Mantiq');
      expect(team.memberIds, contains('u17'));
      expect(team.invitedIds, isNot(contains('u17')));
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the team, captain and both buttons', (tester) async {
      await pumpTeam(tester, await signedIn(invited));

      expect(find.text('TEAM INVITE'), findsOneWidget);
      expect(find.text('Mantiq'), findsOneWidget);
      expect(
        find.text('Captain: Javohir Tojiboyev · 2 members'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Accept'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Decline'), findsOneWidget);
      // can still create their own team instead
      expect(find.widgetWithText(TextFormField, 'Team name'), findsOneWidget);
    });

    testWidgets('a team of one says "1 member"', (tester) async {
      final container = await signedIn(noTeamStudent);
      await container.read(teamsProvider.notifier).createTeam('Yangi Avlod', [
        '240119',
      ]);
      await container.read(authProvider.notifier).signOut();
      await container
          .read(authProvider.notifier)
          .signIn('240119', Seed.password);
      await pumpTeam(tester, container);

      expect(
        find.text('Captain: Gulnora Xolmatova · 1 member'),
        findsOneWidget,
      );
    });

    testWidgets('accept joins the team', (tester) async {
      await pumpTeam(tester, await signedIn(invited));

      await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
      await tester.pumpAndSettle();

      expect(find.text('TEAM INVITE'), findsNothing);
      expect(find.text('3 of 6 players'), findsOneWidget);
      expect(find.text('Akmal Rustamov (you)'), findsOneWidget);
      expect(find.text('You joined Mantiq'), findsOneWidget);
    });

    testWidgets('decline removes the card', (tester) async {
      await pumpTeam(tester, await signedIn(invited));

      await tester.tap(find.widgetWithText(FilledButton, 'Decline'));
      await tester.pumpAndSettle();

      expect(find.text('TEAM INVITE'), findsNothing);
      expect(find.text("You're not in a team yet"), findsOneWidget);
    });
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
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(result, isA<Team>());
    expect((result as Team).name, 'Night Owls');
    expect(find.text('open'), findsOneWidget);
  });

  group('captain and members', () {
    // 240101 captains Bilimdonlar (with 240102-240104), 240102 is a member
    Future<void> confirm(WidgetTester tester, String action) async {
      await tester.tap(find.widgetWithText(FilledButton, action).last);
      await tester.pumpAndSettle();
    }

    testWidgets('captain removes a member after confirming', (tester) async {
      await pumpTeam(tester, await signedIn('240101'));

      await tester.tap(find.byTooltip('Remove Jasur Aliyev'));
      await tester.pumpAndSettle();
      expect(find.text('Remove Jasur Aliyev?'), findsOneWidget);

      await confirm(tester, 'Remove');
      expect(find.text('Jasur Aliyev'), findsNothing);
      expect(find.text('3 of 6 players'), findsOneWidget);
    });

    testWidgets('cancel keeps the member', (tester) async {
      await pumpTeam(tester, await signedIn('240101'));

      await tester.tap(find.byTooltip('Remove Jasur Aliyev'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Jasur Aliyev'), findsOneWidget);
    });

    // Mantiq: captain 240115, member 240116, 240117 invited
    testWidgets('captain cancels a pending invite', (tester) async {
      final container = await signedIn('240115');
      await pumpTeam(tester, container);
      expect(find.text('2 of 6 players · 1 pending'), findsOneWidget);

      await tester.tap(find.byTooltip('Cancel invite for Akmal Rustamov'));
      await tester.pumpAndSettle();
      expect(
        find.text('Cancel the invite for Akmal Rustamov?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      expect(find.text('Akmal Rustamov'), findsOneWidget);

      await tester.tap(find.byTooltip('Cancel invite for Akmal Rustamov'));
      await tester.pumpAndSettle();
      await confirm(tester, 'Cancel invite');

      expect(find.text('Akmal Rustamov'), findsNothing);
      expect(find.text('2 of 6 players'), findsOneWidget);
      final mantiq = container
          .read(teamsProvider)
          .value!
          .firstWhere((t) => t.name == 'Mantiq');
      expect(mantiq.invitedIds, isEmpty);
    });

    testWidgets('members can\'t cancel invites', (tester) async {
      await pumpTeam(tester, await signedIn('240116'));

      expect(find.text('Akmal Rustamov'), findsOneWidget);
      expect(find.byTooltip('Cancel invite for Akmal Rustamov'), findsNothing);
    });

    testWidgets('captain invites more players until the team is full', (
      tester,
    ) async {
      await pumpTeam(tester, await signedIn('240101'));
      expect(find.text('INVITE PLAYERS'), findsOneWidget);

      await addId(tester, '240102');
      expect(find.text('Jasur Aliyev is already in your team'), findsOneWidget);
      await addId(tester, '240105');
      expect(find.text('Bekzod Rahimov is already in a team'), findsOneWidget);

      await addId(tester, '240119');
      expect(find.text('Temur Ismoilov'), findsOneWidget);
      expect(find.text('4 of 6 players · 1 pending'), findsOneWidget);

      await addId(tester, '240119');
      expect(find.text('Temur Ismoilov is already invited'), findsOneWidget);

      await addId(tester, '240120');
      expect(
        find.text('The team is full (6 players with invites).'),
        findsOneWidget,
      );
      expect(idField, findsNothing);
    });

    testWidgets('members have no captain controls', (tester) async {
      await pumpTeam(tester, await signedIn('240102'));

      expect(find.text('Jasur Aliyev (you)'), findsOneWidget);
      expect(find.byIcon(Icons.person_remove_outlined), findsNothing);
      expect(find.text('INVITE PLAYERS'), findsNothing);
    });

    testWidgets('last player of a team that played: closed, not deleted', (
      tester,
    ) async {
      // Mantiq played Weekly Zakovat #5, captain 240115 with 240116
      final container = await signedIn('240115');
      await container.read(teamsProvider.notifier).removeMember('t5', 'u16');
      await pumpTeam(tester, container);

      await tester.tap(find.widgetWithText(FilledButton, 'Leave team'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "You're the last player, so the team will be closed. "
          'Its past results stay.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('member leaves and sees the create form', (tester) async {
      await pumpTeam(tester, await signedIn('240102'));

      await tester.tap(find.widgetWithText(FilledButton, 'Leave team'));
      await tester.pumpAndSettle();
      expect(
        find.text('You can join another team or create your own.'),
        findsOneWidget,
      );

      await confirm(tester, 'Leave');
      expect(find.text("You're not in a team yet"), findsOneWidget);
    });

    testWidgets('captain leaving hands the team to the next member', (
      tester,
    ) async {
      final container = await signedIn('240101');
      await pumpTeam(tester, container);

      await tester.tap(find.widgetWithText(FilledButton, 'Leave team'));
      await tester.pumpAndSettle();
      expect(find.text('Jasur Aliyev becomes the captain.'), findsOneWidget);

      await confirm(tester, 'Leave');
      expect(find.text("You're not in a team yet"), findsOneWidget);
      final team = container
          .read(teamsProvider)
          .value!
          .firstWhere((t) => t.name == 'Bilimdonlar');
      expect(team.captainId, 'u02');
    });
  });
}
