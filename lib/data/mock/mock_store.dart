import 'dart:async';

import '../../models/models.dart';
import 'seed_data.dart';

/// In-memory "database" shared by all mock repositories, so a change made
/// through one of them (say, a user's teamId) is seen by the others.
class MockStore {
  MockStore({
    Map<String, AppUser>? users,
    Map<String, String>? passwords,
    Map<String, Team>? teams,
    Map<String, Game>? games,
    Map<String, Question>? questions,
    this.latency = const Duration(milliseconds: 300),
  }) : users = users ?? {},
       passwords = passwords ?? {},
       teams = teams ?? {},
       games = games ?? {},
       questions = questions ?? {};

  /// Store filled with the demo data from seed_data.dart.
  factory MockStore.seeded({
    DateTime? now,
    Duration latency = const Duration(milliseconds: 300),
  }) {
    final seed = Seed.build(now ?? DateTime.now());
    return MockStore(
      users: {for (final u in seed.users) u.id: u},
      passwords: {for (final u in seed.users) u.studentId: Seed.password},
      teams: {for (final t in seed.teams) t.id: t},
      games: {for (final g in seed.games) g.id: g},
      questions: {for (final q in seed.questions) q.id: q},
      latency: latency,
    );
  }

  final Map<String, AppUser> users;
  final Map<String, String> passwords; // studentId -> password
  final Map<String, Team> teams;
  final Map<String, Game> games;
  final Map<String, Question> questions;

  /// Fake network delay so loading spinners show up. Tests pass zero.
  final Duration latency;

  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  String newId(String prefix) => '$prefix-new-${_nextId++}';

  Future<void> delay() =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency);

  void notify() => _changes.add(null);

  /// Emits [read]() now and again after every change.
  ///
  /// Not an async* generator on purpose: that only starts listening after
  /// the first value is delivered, so a change made right away got lost.
  Stream<T> watch<T>(T Function() read) {
    StreamSubscription<void>? sub;
    late final StreamController<T> controller;
    controller = StreamController<T>(
      onListen: () {
        sub = _changes.stream.listen((_) => controller.add(read()));
        controller.add(read());
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  Future<void> dispose() => _changes.close();
}
