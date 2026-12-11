import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data.dart';
import '../models/models.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// All teams, updated live.
final teamsProvider = StreamNotifierProvider<TeamsNotifier, List<Team>>(
  TeamsNotifier.new,
);

/// The current user's team, or null if they don't have one (or the data is
/// still loading).
final myTeamProvider = Provider<Team?>((ref) {
  final teamId = ref.watch(authProvider).value?.teamId;
  if (teamId == null) return null;
  final teams = ref.watch(teamsProvider).value ?? const [];
  for (final team in teams) {
    if (team.id == teamId) return team;
  }
  return null;
});

class TeamsNotifier extends StreamNotifier<List<Team>> {
  TeamRepository get _teams => ref.read(teamRepositoryProvider);
  AuthRepository get _users => ref.read(authRepositoryProvider);

  @override
  Stream<List<Team>> build() => ref.watch(teamRepositoryProvider).watchTeams();

  /// Creates a team with the current user as captain and invites the given
  /// student IDs. Returns the new team.
  Future<Team> createTeam(String name, List<String> inviteStudentIds) async {
    final me = currentUserOrThrow(ref);
    final invited = <String>[];
    for (final studentId in inviteStudentIds) {
      invited.add((await _userByStudentId(studentId)).id);
    }

    final team = await _teams.createTeam(
      Team(
        id: '',
        name: name,
        captainId: me.id,
        memberIds: [me.id],
        invitedIds: invited,
      ),
    );
    await _users.updateUser(me.copyWith(teamId: team.id));
    return team;
  }

  /// Invites a student to the team by their student ID.
  Future<void> invite(String teamId, String studentId) async {
    final team = await _team(teamId);
    final user = await _userByStudentId(studentId);
    if (team.isInvited(user.id) || team.hasMember(user.id)) return;
    await _teams.updateTeam(
      team.copyWith(invitedIds: [...team.invitedIds, user.id]),
    );
  }

  /// The current user joins a team they were invited to.
  Future<void> acceptInvite(String teamId) async {
    final me = currentUserOrThrow(ref);
    final team = await _team(teamId);
    await _teams.updateTeam(
      team.copyWith(
        memberIds: [...team.memberIds, me.id],
        invitedIds: team.invitedIds.where((id) => id != me.id).toList(),
      ),
    );
    await _users.updateUser(me.copyWith(teamId: teamId));
  }

  /// The current user says no to an invite.
  Future<void> declineInvite(String teamId) async {
    final me = currentUserOrThrow(ref);
    final team = await _team(teamId);
    await _teams.updateTeam(
      team.copyWith(
        invitedIds: team.invitedIds.where((id) => id != me.id).toList(),
      ),
    );
  }

  /// Takes a member out of the team (the captain does this).
  Future<void> removeMember(String teamId, String userId) async {
    final team = await _team(teamId);
    await _teams.updateTeam(
      team.copyWith(
        memberIds: team.memberIds.where((id) => id != userId).toList(),
      ),
    );
    final user = await _users.getUser(userId);
    if (user != null && user.teamId == teamId) {
      await _users.updateUser(user.copyWith(clearTeam: true));
    }
  }

  /// The current user leaves the team. If the captain leaves, the next
  /// member becomes captain. If nobody is left, the team is deleted.
  Future<void> leaveTeam(String teamId) async {
    final me = currentUserOrThrow(ref);
    final team = await _team(teamId);
    final rest = team.memberIds.where((id) => id != me.id).toList();

    if (rest.isEmpty) {
      await _teams.deleteTeam(teamId);
    } else {
      await _teams.updateTeam(
        team.copyWith(
          memberIds: rest,
          captainId: team.isCaptain(me.id) ? rest.first : null,
        ),
      );
    }
    await _users.updateUser(me.copyWith(clearTeam: true));
  }

  Future<Team> _team(String id) async {
    final team = await _teams.getTeam(id);
    if (team == null) throw const RepositoryException('Team not found');
    return team;
  }

  Future<AppUser> _userByStudentId(String studentId) async {
    final user = await _users.findByStudentId(studentId);
    if (user == null) {
      throw RepositoryException('No student with ID ${studentId.trim()}');
    }
    return user;
  }
}
