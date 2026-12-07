import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/app.dart';

void main() {
  testWidgets('app opens on the Auth placeholder', (tester) async {
    await tester.pumpWidget(const ZakovatApp());
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Auth'), findsOneWidget);
  });

  testWidgets('every route opens its own screen', (tester) async {
    await tester.pumpWidget(const ZakovatApp());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    const expected = {
      AppRoutes.auth: ('Auth', null),
      AppRoutes.home: ('Home', null),
      AppRoutes.gameDetails: ('Game Details', 'g1'),
      AppRoutes.team: ('Team', true),
      AppRoutes.game: ('Game Page', 'g1'),
      AppRoutes.pastQuestions: ('Past Questions', null),
      AppRoutes.profile: ('Profile', null),
      AppRoutes.dashboard: ('Dashboard', null),
      AppRoutes.gameControl: ('Game Control', 'g1'),
    };
    expect(expected.keys.toSet(), AppRoutes.all.toSet());

    for (final MapEntry(key: route, value: (title, args)) in expected.entries) {
      navigator.pushNamed(route, arguments: args);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, title), findsOneWidget, reason: route);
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
