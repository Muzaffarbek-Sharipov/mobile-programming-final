import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data.dart';
import '../models/models.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';
import 'teams_provider.dart';

/// All games sorted by start time, updated live. Filter by status in the
/// screen:
///
/// ```dart
/// final games = ref.watch(gamesProvider);  // AsyncValue<List<Game>>
/// final live = games.value?.where((g) => g.status == GameStatus.live);
/// ```
final gamesProvider = StreamNotifierProvider<GamesNotifier, List<Game>>(
  GamesNotifier.new,
);

/// Sorted leaderboard of one game: highest total first, ties by team name.
/// Empty while the data is loading.
final leaderboardProvider = Provider.family<List<LeaderboardEntry>, String>((
  ref,
  gameId,
) {
  final games = ref.watch(gamesProvider).value ?? const [];
  final teams = ref.watch(teamsProvider).value ?? const [];

  Game? game;
  for (final g in games) {
    if (g.id == gameId) game = g;
  }
  if (game == null) return const [];

  final names = {for (final t in teams) t.id: t.name};
  final rows =
      [
        for (final id in game.registeredTeamIds)
          (id: id, name: names[id] ?? 'Unknown team', total: game.totalFor(id)),
      ]..sort((a, b) {
        final byTotal = b.total.compareTo(a.total);
        return byTotal != 0 ? byTotal : a.name.compareTo(b.name);
      });

  return [
    for (final row in rows)
      LeaderboardEntry(
        teamId: row.id,
        teamName: row.name,
        rounds: game.scores[row.id] ?? const [],
        total: row.total,
        // place of the first team with this total, so ties share it
        rank: rows.indexWhere((r) => r.total == row.total) + 1,
      ),
  ];
});

// Score changes we can undo, per game. Kept outside the notifier so it
// survives the notifier rebuilding.
final _undoProvider = Provider<Map<String, List<_ScoreChange>>>((ref) => {});

typedef _ScoreChange = ({String teamId, int round, int before});

class GamesNotifier extends StreamNotifier<List<Game>> {
  GameRepository get _repo => ref.read(gameRepositoryProvider);
  Map<String, List<_ScoreChange>> get _undo => ref.read(_undoProvider);
  DateTime _now() => ref.read(clockProvider)();

  // Score changes of one game run one after another. Without this two quick
  // taps both read the same old score and one point got lost.
  final _queues = <String, Future<void>>{};

  Future<void> _inOrder(String gameId, Future<void> Function() change) {
    final previous = _queues[gameId] ?? Future<void>.value();
    final next = previous.catchError((_) {}).then((_) => change());
    _queues[gameId] = next;
    return next;
  }

  @override
  Stream<List<Game>> build() => ref.watch(gameRepositoryProvider).watchGames();

  /// Publishes a new game (coordinator). Returns it with its new id.
  /// Throws if a field breaks the rules in [checkGame].
  Future<Game> createGame(Game g) async {
    _requireCoordinator();
    _throwIfBad(checkGame(g, now: _now()));
    return _repo.createGame(
      g.copyWith(
        status: GameStatus.upcoming,
        currentRound: 0,
        registeredTeamIds: const [],
        scores: const {},
      ),
    );
  }

  /// Saves changes from the Edit Game form (coordinator). Registrations and
  /// scores are kept from the stored game, the form can't overwrite them.
  Future<void> updateGame(Game g) async {
    _requireCoordinator();
    final stored = await _game(g.id);
    _throwIfBad(checkGame(g, now: _now(), existing: stored));
    await _repo.updateGame(
      g.copyWith(
        status: stored.status,
        currentRound: stored.currentRound,
        registeredTeamIds: stored.registeredTeamIds,
        scores: stored.scores,
      ),
    );
  }

  /// Deletes the game and its questions (coordinator).
  Future<void> deleteGame(String gameId) async {
    _requireCoordinator();
    final game = await _game(gameId);
    if (game.status == GameStatus.live) {
      throw const RepositoryException('End the game before deleting it');
    }
    await _repo.deleteGame(gameId);
    _undo.remove(gameId);
  }

  /// Registers the current user's team. Only the captain can do it, and
  /// only while the game is upcoming, not full and before the deadline.
  /// Each problem throws a [RepositoryException] with its own message.
  Future<void> register(String gameId) async {
    final me = currentUserOrThrow(ref);
    if (me.isCoordinator) {
      throw const RepositoryException("Coordinators don't play");
    }
    final teamId = me.teamId;
    if (teamId == null) {
      throw const RepositoryException('Create or join a team first');
    }
    final team = await ref.read(teamRepositoryProvider).getTeam(teamId);
    if (team == null || !team.isCaptain(me.id)) {
      throw const RepositoryException(
        'Only the team captain can register the team',
      );
    }

    final game = await _game(gameId);
    if (game.isRegistered(teamId)) {
      throw const RepositoryException('Your team is already registered');
    }
    if (game.status != GameStatus.upcoming) {
      throw const RepositoryException('This game has already started');
    }
    if (!_now().isBefore(game.regDeadline)) {
      throw const RepositoryException('The registration deadline has passed');
    }
    if (game.isFull) {
      throw const RepositoryException('Sorry, this game is full');
    }
    // the repository checks full / closed again in one go, for the case
    // where two captains take the last spot at the same moment
    await _repo.registerTeam(gameId, teamId);
  }

  /// Takes a team out of the game (coordinator). Not allowed once the game
  /// is finished, the results are final.
  Future<void> removeTeam(String gameId, String teamId) async {
    _requireCoordinator();
    final game = await _game(gameId);
    if (game.status == GameStatus.finished) {
      throw const RepositoryException("A finished game can't be changed");
    }
    await _repo.unregisterTeam(gameId, teamId);
  }

  /// Goes live in round 1 (coordinator). Registration closes.
  Future<void> startGame(String gameId) async {
    _requireCoordinator();
    final game = await _game(gameId);
    if (game.status != GameStatus.upcoming) {
      throw const RepositoryException('This game has already started');
    }
    if (game.registeredTeamIds.isEmpty) {
      throw const RepositoryException('No teams are registered yet');
    }
    final live = (state.value ?? const <Game>[]).where(
      (g) => g.status == GameStatus.live && g.id != gameId,
    );
    if (live.isNotEmpty) {
      throw RepositoryException('"${live.first.title}" is still live');
    }
    await _repo.updateGame(
      game.copyWith(status: GameStatus.live, currentRound: 1),
    );
  }

  /// Moves the live game to [round] (1-based, coordinator).
  Future<void> setRound(String gameId, int round) async {
    _requireCoordinator();
    final game = await _liveGame(gameId);
    if (round < 1 || round > game.roundCount) {
      throw RepositoryException('This game has ${game.roundCount} rounds');
    }
    await _repo.updateGame(game.copyWith(currentRound: round));
  }

  /// Finishes the live game (coordinator). Scores are final and questions
  /// become visible to students in Past Questions.
  Future<void> endGame(String gameId) async {
    _requireCoordinator();
    final game = await _liveGame(gameId);
    await _repo.updateGame(game.copyWith(status: GameStatus.finished));
    _undo.remove(gameId);
  }

  /// Changes one team's score for one round of the live game
  /// (coordinator). Pass [delta] for the + / − buttons or [value] to type a
  /// number. Scores never go below 0. Rounds that haven't started can't be
  /// scored.
  Future<void> updateScore(
    String gameId,
    String teamId,
    int round, {
    int? delta,
    int? value,
  }) async {
    assert(
      (delta == null) != (value == null),
      'Pass either delta or value, not both',
    );
    _requireCoordinator();
    return _inOrder(gameId, () async {
      final game = await _liveGame(gameId);
      if (!game.isRegistered(teamId)) {
        throw const RepositoryException('This team is not in the game');
      }
      if (round < 1 || round > game.currentRound) {
        throw RepositoryException("Round $round hasn't started yet");
      }

      final rounds = game.scores[teamId] ?? const [];
      final before = round <= rounds.length ? rounds[round - 1] : 0;
      final after = value ?? before + (delta ?? 0);
      final clamped = after < 0 ? 0 : after;
      if (clamped == before) return;

      // Recorded before the write: with Firebase the new score can reach the
      // screen before setScore returns, and Undo should already be enabled.
      final change = (teamId: teamId, round: round, before: before);
      final history = _undo[gameId] ??= [];
      history.add(change);
      try {
        await _repo.setScore(gameId, teamId, round, clamped);
      } catch (_) {
        history.remove(change);
        rethrow;
      }
    });
  }

  /// Reverts the last score change of this game. Does nothing if there is
  /// nothing to undo.
  Future<void> undo(String gameId) async {
    _requireCoordinator();
    return _inOrder(gameId, () async {
      final history = _undo[gameId];
      if (history == null || history.isEmpty) return;
      final last = history.removeLast();
      await _repo.setScore(gameId, last.teamId, last.round, last.before);
    });
  }

  /// Whether [undo] would do something. Read it after a score change, e.g.
  /// `onPressed: notifier.canUndo(id) ? () => notifier.undo(id) : null`.
  bool canUndo(String gameId) => _undo[gameId]?.isNotEmpty ?? false;

  void _requireCoordinator() {
    if (!currentUserOrThrow(ref).isCoordinator) {
      throw const RepositoryException('Only coordinators can do this');
    }
  }

  void _throwIfBad(String? problem) {
    if (problem != null) throw RepositoryException(problem);
  }

  Future<Game> _game(String id) async {
    final game = await _repo.getGame(id);
    if (game == null) throw const RepositoryException('Game not found');
    return game;
  }

  Future<Game> _liveGame(String id) async {
    final game = await _game(id);
    if (game.status != GameStatus.live) {
      throw const RepositoryException('This game is not live');
    }
    return game;
  }
}

/// Checks a game from the Create / Edit form. Returns the first problem as
/// a message, or null if the game is fine. [existing] is the stored game
/// when editing.
///
/// The form shows the same messages under each field, this is the last
/// line of defense.
String? checkGame(Game g, {required DateTime now, Game? existing}) {
  if (g.title.trim().isEmpty) return 'Enter a title';
  if (g.place.trim().isEmpty) return 'Enter a place';
  if (g.teamLimit < 2 || g.teamLimit > 50) {
    return 'Team limit must be between 2 and 50';
  }
  if (g.roundCount < 1 || g.roundCount > 10) {
    return 'Rounds must be between 1 and 10';
  }
  if (existing != null && g.teamLimit < existing.registeredTeamIds.length) {
    return '${existing.registeredTeamIds.length} teams are already '
        'registered, the limit can\'t be lower';
  }

  // dates only matter before the game starts
  final upcoming = existing == null || existing.status == GameStatus.upcoming;
  if (upcoming) {
    // on game day the start may already be past, fixing the place must
    // still work, so only a new start time has to be in the future
    final startChanged = existing == null || g.startTime != existing.startTime;
    if (startChanged && !g.startTime.isAfter(now)) {
      return 'The start must be in the future';
    }
    if (!g.regDeadline.isBefore(g.startTime)) {
      return 'The deadline must be before the start';
    }
  }
  return null;
}
