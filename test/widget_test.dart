import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/screens/auth/auth_screen.dart';

void main() {
  testWidgets('app opens on the Auth screen', (tester) async {
    await tester.pumpWidget(const ZakovatApp());
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('Back on the login screen leaves the app', (tester) async {
    await tester.pumpWidget(const ZakovatApp());
    await tester.pumpAndSettle();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);
    // false: nothing to pop, the system closes the app
    expect(await tester.binding.handlePopRoute(), isFalse);
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Page not found'), findsNothing);
  });

  testWidgets('a deep link still starts at the login screen', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = AppRoutes.dashboard;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(const ZakovatApp());
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('every route opens its own screen', (tester) async {
    await tester.pumpWidget(const ZakovatApp());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    const expected = {
      AppRoutes.auth: (null, null), // no app bar, checked by type
      AppRoutes.home: ('Games', null),
      AppRoutes.gameDetails: ('Game details', 'g1'),
      AppRoutes.team: ('Team', true),
      AppRoutes.game: ('Game Page', 'g1'),
      AppRoutes.pastQuestions: ('Past Questions', null),
      AppRoutes.profile: ('Profile', null),
      AppRoutes.dashboard: ('Dashboard', null),
      AppRoutes.gameControl: ('Weekly Zakovat #7', 'g1'), // g1 is upcoming
    };
    expect(expected.keys.toSet(), AppRoutes.all.toSet());

    for (final MapEntry(key: route, value: (title, args)) in expected.entries) {
      navigator.pushNamed(route, arguments: args);
      await tester.pumpAndSettle();
      if (title == null) {
        // the first Auth screen is offstage under the pushed one
        expect(find.byType(AuthScreen), findsOneWidget, reason: route);
      } else {
        expect(
          find.widgetWithText(AppBar, title),
          findsOneWidget,
          reason: route,
        );
      }
      navigator.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a game route without a gameId shows "Page not found"', (
    tester,
  ) async {
    await tester.pumpWidget(const ZakovatApp());
    await tester.pumpAndSettle();

    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(AppRoutes.game);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Page not found'), findsOneWidget);
  });
}
