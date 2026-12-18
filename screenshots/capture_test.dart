// Renders the README screenshots into docs/screenshots/ on a 390 x 844
// phone with the real Roboto and Material Icons fonts.
//
//   flutter test screenshots --update-goldens
//
// Kept out of test/ so the normal `flutter test` run doesn't compare them.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';

const _root = Key('screen');

Future<void> _loadFont(String family, List<String> files) async {
  // the test runner lives in bin/cache/artifacts/engine/<platform>/
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  final dir = '${artifacts.path}/material_fonts';
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File('$dir/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', [
      'roboto-light.ttf',
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-black.ttf',
    ]);
    await _loadFont('MaterialIcons', ['materialicons-regular.otf']);
  });

  // SVGs decode off the fake clock, so give them real time, then repaint
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockStoreProvider.overrideWithValue(
            MockStore.seeded(latency: Duration.zero),
          ),
        ],
        child: const RepaintBoundary(key: _root, child: ZakovatApp()),
      ),
    );
    await settle(tester);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester);
    await expectLater(
      find.byKey(_root),
      matchesGoldenFile('../docs/screenshots/$name.png'),
    );
  }

  Future<void> logIn(WidgetTester tester, String id) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Student ID'),
      id,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      Seed.password,
    );
    final button = find.widgetWithText(FilledButton, 'Log in');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await settle(tester);
  }

  NavigatorState nav(WidgetTester tester) =>
      tester.state<NavigatorState>(find.byType(Navigator).first);

  Future<void> open(WidgetTester tester, String route, [Object? args]) async {
    nav(tester).pushNamed(route, arguments: args);
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    nav(tester).pop();
    await settle(tester);
  }

  testWidgets('student screens', (tester) async {
    await start(tester);
    await shot(tester, '1_login');

    await logIn(tester, '240101');
    await shot(tester, '2_home');

    await open(tester, AppRoutes.gameDetails, 'g1');
    await shot(tester, '3_game_details');
    await back(tester);

    await open(tester, AppRoutes.team);
    await shot(tester, '4_team');
    await back(tester);

    await open(tester, AppRoutes.game, 'g3');
    await shot(tester, '5_game_page');
    await back(tester);

    await open(tester, AppRoutes.game, 'g4');
    await shot(tester, '5b_final_results');
    await back(tester);

    await open(tester, AppRoutes.pastQuestions);
    await shot(tester, '6_past_questions');
    await back(tester);

    await open(tester, AppRoutes.profile);
    await shot(tester, '9_profile');
  });

  testWidgets('no team yet', (tester) async {
    await start(tester);
    await logIn(tester, '240118');
    await open(tester, AppRoutes.team);
    await shot(tester, '4b_no_team');
  });

  testWidgets('coordinator screens', (tester) async {
    await start(tester);
    await logIn(tester, '100001');
    await shot(tester, '7_dashboard');

    await tester.tap(find.text('Live'));
    await settle(tester);
    await shot(tester, '7b_dashboard_live');

    await open(tester, AppRoutes.gameControl, 'g3');
    await shot(tester, '8_game_control');
  });
}
