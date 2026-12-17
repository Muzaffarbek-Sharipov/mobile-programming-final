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

// Auth, Team and Profile on a small phone (320 x 640) with text at 130%.
// Any overflow throws, so these fail if something doesn't fit.
void main() {
  Future<void> pumpSmall(
    WidgetTester tester,
    Widget screen, {
    String? studentId,
  }) async {
    tester.view.physicalSize = const Size(960, 1920);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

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
        child: MaterialApp(home: screen, onGenerateRoute: onGenerateRoute),
      ),
    );
    await tester.pumpAndSettle();
  }

  // scrolls through the first list on screen so every row gets laid out
  Future<void> scrollToEnd(WidgetTester tester) async {
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(scrollable, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('auth: log in', (tester) async {
    await pumpSmall(tester, const AuthScreen());
    expect(find.text('Zakovat Club'), findsOneWidget);
  });

  testWidgets('auth: sign up with errors showing', (tester) async {
    await pumpSmall(tester, const AuthScreen());
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Phone'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Phone'));
    await tester.pumpAndSettle();
    await scrollToEnd(tester);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    await scrollToEnd(tester);
    expect(find.text('Enter your phone number'), findsOneWidget);
  });

  testWidgets('team: create form with invite card', (tester) async {
    await pumpSmall(tester, const TeamScreen(), studentId: '240117');
    expect(find.text('TEAM INVITE'), findsOneWidget);
    await scrollToEnd(tester);
  });

  testWidgets('team: captain view', (tester) async {
    await pumpSmall(tester, const TeamScreen(), studentId: '240101');
    expect(find.text('Bilimdonlar'), findsOneWidget);
    await scrollToEnd(tester);
  });

  testWidgets('team: long error under the ID field', (tester) async {
    await pumpSmall(tester, const TeamScreen(), studentId: '240118');
    final field = find.widgetWithText(TextField, "Teammate's student ID");
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, '240102');
    await tester.tap(find.byTooltip('Add teammate'));
    await tester.pumpAndSettle();
    expect(find.text('Jasur Aliyev is already in a team'), findsOneWidget);
  });

  testWidgets('profile: student', (tester) async {
    await pumpSmall(tester, const ProfileScreen(), studentId: '240101');
    expect(find.text('Aziza Karimova'), findsOneWidget);
    await scrollToEnd(tester);
  });

  testWidgets('profile: edit contact sheet', (tester) async {
    await pumpSmall(tester, const ProfileScreen(), studentId: '240101');
    await tester.tap(find.byTooltip('Edit contact'));
    await tester.pumpAndSettle();
    expect(find.text('Edit contact'), findsOneWidget);
  });
}
