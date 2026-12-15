import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/app.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/providers/providers.dart';

/// Pumps [home] on the seed data, logged in as the seed coordinator
/// (100001), on a 390 x 844 phone. Returns the provider container so tests
/// can check what was saved.
///
/// Seed games: g1, g2 upcoming (g2 full), g3 live in round 2 of 3,
/// g4 to g6 finished (g6 has no questions).
Future<ProviderContainer> pumpAsCoordinator(
  WidgetTester tester,
  Widget home,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer.test(
    overrides: [
      mockStoreProvider.overrideWithValue(
        MockStore.seeded(latency: Duration.zero),
      ),
    ],
  );
  await container.read(authProvider.notifier).signIn('100001', Seed.password);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: home, onGenerateRoute: onGenerateRoute),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}
