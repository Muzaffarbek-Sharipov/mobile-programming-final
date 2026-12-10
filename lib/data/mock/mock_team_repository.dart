import '../../models/models.dart';
import '../repository_exception.dart';
import '../team_repository.dart';
import 'mock_store.dart';

class MockTeamRepository implements TeamRepository {
  MockTeamRepository(this._store);

  final MockStore _store;

  @override
  Stream<List<Team>> watchTeams() => _store.watch(
    () =>
        _store.teams.values.toList()..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<Team?> getTeam(String id) async {
    await _store.delay();
    return _store.teams[id];
  }

  @override
  Future<Team> createTeam(Team team) async {
    await _store.delay();
    final name = team.name.trim().toLowerCase();
    if (_store.teams.values.any((t) => t.name.toLowerCase() == name)) {
      throw const RepositoryException('This team name is already taken');
    }
    final created = Team(
      id: _store.newId('t'),
      name: team.name.trim(),
      captainId: team.captainId,
      memberIds: team.memberIds,
      invitedIds: team.invitedIds,
    );
    _store.teams[created.id] = created;
    _store.notify();
    return created;
  }

  @override
  Future<void> updateTeam(Team team) async {
    await _store.delay();
    if (!_store.teams.containsKey(team.id)) {
      throw const RepositoryException('Team not found');
    }
    _store.teams[team.id] = team;
    _store.notify();
  }

  @override
  Future<void> deleteTeam(String id) async {
    await _store.delay();
    _store.teams.remove(id);
    _store.notify();
  }
}
