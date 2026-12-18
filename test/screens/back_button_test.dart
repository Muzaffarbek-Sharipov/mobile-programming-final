import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/screens/dashboard/dashboard_screen.dart';

import 'coordinator_harness.dart';

/// #82: every pushed screen shows the wireframe "<" chevron, not the
/// default arrow. The icon comes from Wf.theme, so no screen sets it itself.
void main() {
  const screens = <(String, Object?)>[
    (AppRoutes.gameControl, 'g1'),
    (AppRoutes.pastQuestions, null),
    (AppRoutes.profile, null),
    (AppRoutes.team, null),
  ];

  for (final (route, args) in screens) {
    testWidgets('$route shows a chevron back button', (tester) async {
      await pumpAsCoordinator(tester, const DashboardScreen());

      final context = tester.element(find.byType(DashboardScreen));
      Navigator.of(context).pushNamed(route, arguments: args);
      await tester.pumpAndSettle();

      final back = find.byType(BackButton);
      expect(back, findsOneWidget);
      expect(
        find.descendant(of: back, matching: find.byIcon(Icons.chevron_left)),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.arrow_back), findsNothing);

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);
    });
  }
}
