import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/auth/auth_screen.dart';
import 'package:zakovat_club/screens/dashboard/dashboard_screen.dart';
import 'package:zakovat_club/screens/home/home_screen.dart';

void main() {
  Future<void> pumpAuth(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockStoreProvider.overrideWithValue(
            MockStore.seeded(latency: Duration.zero),
          ),
        ],
        child: const MaterialApp(
          initialRoute: AppRoutes.auth,
          onGenerateRoute: onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final submit = find.byType(FilledButton);

  Future<void> logIn(WidgetTester tester, String id, String password) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Student ID'),
      id,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      password,
    );
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
  }

  testWidgets('log in mode shows only student ID and password', (tester) async {
    await pumpAuth(tester);

    expect(find.widgetWithText(TextFormField, 'Student ID'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
    expect(find.text('Full name'), findsNothing);
    expect(find.text('Faculty'), findsNothing);
  });

  testWidgets('switching mode keeps the typed ID and password', (tester) async {
    String fieldText(String label) => tester
        .widget<EditableText>(
          find.descendant(
            of: find.widgetWithText(TextFormField, label),
            matching: find.byType(EditableText),
          ),
        )
        .controller
        .text;

    await pumpAuth(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Student ID'),
      '240412',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret1',
    );

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(fieldText('Student ID'), '240412');
    expect(fieldText('Password'), 'secret1');

    await tester.tap(find.text('Log in').first);
    await tester.pumpAndSettle();
    expect(fieldText('Student ID'), '240412');
    expect(fieldText('Password'), 'secret1');
  });

  testWidgets('switching mode clears old error messages', (tester) async {
    await pumpAuth(tester);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Enter your student ID'), findsOneWidget);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your student ID'), findsNothing);
  });

  testWidgets('sign up adds name, faculty and contact', (tester) async {
    await pumpAuth(tester);

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Faculty'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Telegram'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Phone'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Phone'), findsOneWidget);
  });

  testWidgets('empty form shows errors and stays on Auth', (tester) async {
    await pumpAuth(tester);

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Enter your student ID'), findsOneWidget);
    expect(find.text('Enter a password'), findsOneWidget);
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('sign up validates every field', (tester) async {
    await pumpAuth(tester);
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(submit);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Enter your full name'), findsOneWidget);
    expect(find.text('Choose your faculty'), findsOneWidget);
    expect(find.text('Enter your Telegram username'), findsOneWidget);
  });

  testWidgets('student lands on Home', (tester) async {
    await pumpAuth(tester);
    await logIn(tester, '240101', Seed.password);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
  });

  testWidgets('coordinator lands on Dashboard', (tester) async {
    await pumpAuth(tester);
    await logIn(tester, '100001', Seed.password);

    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('wrong password shows a message', (tester) async {
    await pumpAuth(tester);
    await logIn(tester, '240101', 'wrong-password');

    expect(find.text('Wrong student ID or password'), findsOneWidget);
    expect(find.byType(AuthScreen), findsOneWidget);
  });
}
