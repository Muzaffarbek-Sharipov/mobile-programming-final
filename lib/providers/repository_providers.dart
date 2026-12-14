import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data.dart';
import '../data/mock/mock_repositories.dart';

// Which backend the app talks to. Right now everything runs on the
// in-memory mocks. On Day 6+ the Firebase repositories replace these four
// lines and nothing else in the app has to change.
//
// Screens never read these directly, they go through the providers in
// auth_provider.dart, teams_provider.dart, games_provider.dart and
// questions_provider.dart.

/// Shared in-memory data for the mocks. Tests override this with
/// `MockStore.seeded(latency: Duration.zero)`.
final mockStoreProvider = Provider<MockStore>((ref) {
  final store = MockStore.seeded();
  ref.onDispose(store.dispose);
  return store;
});

/// The current time. Tests override it to check deadlines without
/// touching the seed data.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => MockAuthRepository(ref.watch(mockStoreProvider)),
);

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => MockTeamRepository(ref.watch(mockStoreProvider)),
);

final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => MockGameRepository(
    ref.watch(mockStoreProvider),
    clock: ref.watch(clockProvider),
  ),
);

final questionRepositoryProvider = Provider<QuestionRepository>(
  (ref) => MockQuestionRepository(ref.watch(mockStoreProvider)),
);
