import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/game_details/game_details_screen.dart';
import 'package:zakovat_club/screens/home/home_screen.dart';

// Home and Game Details on a common Android phone (360 x 780) with text at
// 130%. Any overflow throws, so these fail if something doesn't fit.
void main() {
  Future<void> pumpPhone(
    WidgetTester tester,
    Widget screen, {
    required String studentId,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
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
    await container
        .read(authProvider.notifier)
        .signIn(studentId, Seed.password);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: screen, onGenerateRoute: onGenerateRoute),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollToEnd(WidgetTester tester) async {
    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 8; i++) {
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('home: live banner, cards and bottom bar fit', (tester) async {
    await pumpPhone(tester, const HomeScreen(), studentId: '240101');
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('REGISTERED'), findsWidgets);
    await scrollToEnd(tester);
  });

  testWidgets('game details: open game and confirm sheet fit', (tester) async {
    await pumpPhone(
      tester,
      const GameDetailsScreen(gameId: 'g1'),
      studentId: '240112',
    );
    await scrollToEnd(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();
    expect(find.text('CAPTAIN'), findsOneWidget);
  });

  testWidgets('game details: registered and full states fit', (tester) async {
    await pumpPhone(
      tester,
      const GameDetailsScreen(gameId: 'g2'),
      studentId: '240101',
    );
    expect(find.widgetWithText(FilledButton, 'Registered'), findsOneWidget);
    await scrollToEnd(tester);
  });
}
