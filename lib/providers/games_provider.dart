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

  @override
  Stream<List<Game>> build() => ref.watch(gameRepositoryProvider).watchGames();

  /// Publishes a new game. Returns it with its new id.
  Future<Game> createGame(Game g) => _repo.createGame(g);

  /// Saves changes from the Edit Game form.
  Future<void> updateGame(Game g) => _repo.updateGame(g);

  /// Deletes the game and its questions.
  Future<void> deleteGame(String gameId) async {
    await _repo.deleteGame(gameId);
    _undo.remove(gameId);
  }

  /// Registers the current user's team. Throws [RepositoryException] with a
  /// readable message when it can't (full, closed, already in, no team).
  Future<void> register(String gameId) async {
    final me = currentUserOrThrow(ref);
    final teamId = me.teamId;
    if (teamId == null) {
      throw const RepositoryException('Create or join a team first');
    }
    await _repo.registerTeam(gameId, teamId);
  }

  /// Takes a team out of the game (coordinator).
  Future<void> removeTeam(String gameId, String teamId) =>
      _repo.unregisterTeam(gameId, teamId);

  /// Goes live in round 1. Registration closes.
  Future<void> startGame(String gameId) async {
    final game = await _game(gameId);
    await _repo.updateGame(
      game.copyWith(status: GameStatus.live, currentRound: 1),
    );
  }

  /// Moves the live game to [round] (1-based).
  Future<void> setRound(String gameId, int round) async {
    final game = await _game(gameId);
    if (round < 1 || round > game.roundCount) {
      throw RepositoryException('This game has ${game.roundCount} rounds');
    }
    await _repo.updateGame(game.copyWith(currentRound: round));
  }

  /// Finishes the game. Scores are final and questions become visible to
  /// students in Past Questions.
  Future<void> endGame(String gameId) async {
    final game = await _game(gameId);
    await _repo.updateGame(game.copyWith(status: GameStatus.finished));
    _undo.remove(gameId);
  }

  /// Changes one team's score for one round. Pass [delta] for the + / −
  /// buttons or [value] to type a number. Scores never go below 0.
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
    final game = await _game(gameId);
    final rounds = game.scores[teamId] ?? const [];
    final before = round <= rounds.length ? rounds[round - 1] : 0;
    final after = value ?? before + (delta ?? 0);
    final clamped = after < 0 ? 0 : after;
    if (clamped == before) return;

    await _repo.setScore(gameId, teamId, round, clamped);
    (_undo[gameId] ??= []).add((teamId: teamId, round: round, before: before));
  }

  /// Reverts the last score change of this game. Does nothing if there is
  /// nothing to undo.
  Future<void> undo(String gameId) async {
    final history = _undo[gameId];
    if (history == null || history.isEmpty) return;
    final last = history.removeLast();
    await _repo.setScore(gameId, last.teamId, last.round, last.before);
  }

  /// Whether [undo] would do something. Read it after a score change, e.g.
  /// `onPressed: notifier.canUndo(id) ? () => notifier.undo(id) : null`.
  bool canUndo(String gameId) => _undo[gameId]?.isNotEmpty ?? false;

  Future<Game> _game(String id) async {
    final game = await _repo.getGame(id);
    if (game == null) throw const RepositoryException('Game not found');
    return game;
  }
}
