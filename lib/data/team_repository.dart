import '../models/models.dart';

/// The `teams` collection. Rules like "only the captain can invite" live in
/// the providers, this only reads and writes.
abstract class TeamRepository {
  /// All teams, live.
  Stream<List<Team>> watchTeams();

  Future<Team?> getTeam(String id);

  /// [team.id] is ignored, the new id is in the returned team.
  Future<Team> createTeam(Team team);

  Future<void> updateTeam(Team team);

  Future<void> deleteTeam(String id);
}
