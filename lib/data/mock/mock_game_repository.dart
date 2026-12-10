import '../../models/models.dart';
import '../game_repository.dart';
import '../repository_exception.dart';
import 'mock_store.dart';

class MockGameRepository implements GameRepository {
  MockGameRepository(this._store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final MockStore _store;
  final DateTime Function() _clock;

  List<Game> _sorted() =>
      _store.games.values.toList()
        ..sort((a, b) => a.startTime.compareTo(b.startTime));

  @override
  Stream<List<Game>> watchGames() => _store.watch(_sorted);

  @override
  Stream<Game?> watchGame(String id) => _store.watch(() => _store.games[id]);

  @override
  Future<Game?> getGame(String id) async {
    await _store.delay();
    return _store.games[id];
  }

  @override
  Future<Game> createGame(Game game) async {
    await _store.delay();
    final created = Game(
      id: _store.newId('g'),
      title: game.title,
      place: game.place,
      rules: game.rules,
      startTime: game.startTime,
      regDeadline: game.regDeadline,
      teamLimit: game.teamLimit,
      roundCount: game.roundCount,
      currentRound: game.currentRound,
      status: game.status,
      registeredTeamIds: game.registeredTeamIds,
      scores: game.scores,
    );
    _store.games[created.id] = created;
    _store.notify();
    return created;
  }

  @override
  Future<void> updateGame(Game game) async {
    await _store.delay();
    _find(game.id);
    _store.games[game.id] = game;
    _store.notify();
  }

  @override
  Future<void> deleteGame(String id) async {
    await _store.delay();
    _store.games.remove(id);
    _store.questions.removeWhere((_, q) => q.gameId == id);
    _store.notify();
  }

  @override
  Future<void> registerTeam(String gameId, String teamId) async {
    await _store.delay();
    final game = _find(gameId);
    if (game.isRegistered(teamId)) {
      throw const RepositoryException('Your team is already registered');
    }
    if (game.isFull) {
      throw const RepositoryException('Sorry, this game is full');
    }
    if (!game.registrationOpenAt(_clock())) {
      throw const RepositoryException('Registration for this game is closed');
    }
    _store.games[gameId] = game.copyWith(
      registeredTeamIds: [...game.registeredTeamIds, teamId],
    );
    _store.notify();
  }

  @override
  Future<void> unregisterTeam(String gameId, String teamId) async {
    await _store.delay();
    final game = _find(gameId);
    _store.games[gameId] = game.copyWith(
      registeredTeamIds: game.registeredTeamIds
          .where((id) => id != teamId)
          .toList(),
      scores: Map.of(game.scores)..remove(teamId),
    );
    _store.notify();
  }

  @override
  Future<void> setScore(
    String gameId,
    String teamId,
    int round,
    int value,
  ) async {
    await _store.delay();
    final game = _find(gameId);
    if (round < 1 || round > game.roundCount) {
      throw RepositoryException('Round $round does not exist in this game');
    }
    if (value < 0) {
      throw const RepositoryException('Score can not be negative');
    }

    // pad with zeros so round 3 can be set before round 2
    final rounds = [...?game.scores[teamId]];
    while (rounds.length < round) {
      rounds.add(0);
    }
    rounds[round - 1] = value;

    _store.games[gameId] = game.copyWith(
      scores: {...game.scores, teamId: rounds},
    );
    _store.notify();
  }

  Game _find(String id) {
    final game = _store.games[id];
    if (game == null) throw const RepositoryException('Game not found');
    return game;
  }
}
