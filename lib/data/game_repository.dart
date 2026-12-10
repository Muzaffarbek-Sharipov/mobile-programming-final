import '../models/models.dart';

/// The `games` collection.
abstract class GameRepository {
  /// All games sorted by start time, live. The leaderboard listens to this,
  /// so every score change shows up on every phone.
  Stream<List<Game>> watchGames();

  Stream<Game?> watchGame(String id);

  Future<Game?> getGame(String id);

  /// [game.id] is ignored, the new id is in the returned game.
  Future<Game> createGame(Game game);

  Future<void> updateGame(Game game);

  Future<void> deleteGame(String id);

  /// Adds the team to the game. Runs as one transaction in Firebase so two
  /// captains can't take the last spot at the same time.
  /// Throws [RepositoryException] if the game is full, registration is
  /// closed or the team is already in.
  Future<void> registerTeam(String gameId, String teamId);

  /// Removes the team and its scores.
  Future<void> unregisterTeam(String gameId, String teamId);

  /// Sets one team's points for one round (1-based). Only this cell is
  /// written, so two coordinators scoring at once don't overwrite each other.
  Future<void> setScore(String gameId, String teamId, int round, int value);
}
