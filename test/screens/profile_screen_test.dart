import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/auth/auth_screen.dart';
import 'package:zakovat_club/screens/profile/profile_screen.dart';
import 'package:zakovat_club/screens/team/team_screen.dart';

void main() {
  Future<ProviderContainer> pumpProfile(
    WidgetTester tester,
    String? studentId,
  ) async {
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
          home: ProfileScreen(),
          onGenerateRoute: onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('shows the student profile and team', (tester) async {
    await pumpProfile(tester, '240101');

    expect(find.text('Aziza Karimova'), findsOneWidget);
    expect(find.text('STUDENT'), findsOneWidget);
    expect(find.text('240101'), findsOneWidget);
    expect(find.text('Computer Science'), findsOneWidget);
    expect(find.text('@aziza_k'), findsOneWidget);
    expect(find.text('Bilimdonlar'), findsOneWidget);
  });

  testWidgets('student without a team sees "No team yet"', (tester) async {
    await pumpProfile(tester, '240118');

    expect(find.text('No team yet'), findsOneWidget);
  });

  testWidgets('coordinator has a badge and no team row', (tester) async {
    await pumpProfile(tester, '100001');

    expect(find.text('COORDINATOR'), findsOneWidget);
    expect(find.text('Team'), findsNothing);
  });

  testWidgets('team row opens the Team screen', (tester) async {
    await pumpProfile(tester, '240101');

    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();

    expect(find.byType(TeamScreen), findsOneWidget);
  });

  testWidgets('edit contact validates and saves', (tester) async {
    await pumpProfile(tester, '240101');

    await tester.tap(find.byTooltip('Edit contact'));
    await tester.pumpAndSettle();
    expect(find.text('Edit contact'), findsOneWidget);
    // telegram contact opens on the Telegram tab, prefilled
    expect(find.widgetWithText(TextFormField, '@aziza_k'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Phone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Phone'), '123');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Use the format +998 XX XXX XX XX'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone'),
      '+998 90 000 11 22',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Edit contact'), findsNothing);
    expect(find.text('+998 90 000 11 22'), findsOneWidget);
    expect(find.text('Contact updated'), findsOneWidget);
  });

  testWidgets('log out goes to Auth and clears the user', (tester) async {
    final container = await pumpProfile(tester, '240101');

    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);
    expect(container.read(authProvider).value, isNull);
  });

  testWidgets('signed out shows a log in button', (tester) async {
    await pumpProfile(tester, null);

    expect(find.text("You're not logged in"), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });
}
