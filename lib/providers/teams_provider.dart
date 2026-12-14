import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data.dart';
import '../models/models.dart';
import 'auth_provider.dart';
import 'games_provider.dart';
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

/// Members and invited players of a team, by user id. Reloads when the team
/// changes. Use it to show names instead of ids.
final teamMembersProvider = FutureProvider.autoDispose
    .family<Map<String, AppUser>, String>((ref, teamId) async {
      final teams = ref.watch(teamsProvider).value ?? const <Team>[];
      final team = teams.where((t) => t.id == teamId).firstOrNull;
      if (team == null) return const {};

      final users = await ref.read(authRepositoryProvider).getUsers([
        ...team.memberIds,
        ...team.invitedIds,
      ]);
      return {for (final u in users) u.id: u};
    });

class TeamsNotifier extends StreamNotifier<List<Team>> {
  TeamRepository get _teams => ref.read(teamRepositoryProvider);
  AuthRepository get _users => ref.read(authRepositoryProvider);
  GameRepository get _games => ref.read(gameRepositoryProvider);

  @override
  Stream<List<Team>> build() => ref.watch(teamRepositoryProvider).watchTeams();

  /// Creates a team with the current user as captain and invites the given
  /// student IDs. Returns the new team.
  ///
  /// Throws if the user is already in a team, or any invitee can't join
  /// (see [lookUpInvitee]).
  Future<Team> createTeam(String name, List<String> inviteStudentIds) async {
    final me = currentUserOrThrow(ref);
    if (me.isCoordinator) {
      throw const RepositoryException("Coordinators can't create teams");
    }
    if (me.hasTeam) {
      throw const RepositoryException('You are already in a team');
    }
    final ids = inviteStudentIds.map((id) => id.trim()).toSet();
    if (ids.length + 1 > Team.maxSize) {
      throw const RepositoryException(
        'A team has at most ${Team.maxSize} players',
      );
    }

    final invited = <String>[];
    for (final studentId in ids) {
      if (studentId == me.studentId) continue;
      invited.add((await lookUpInvitee(studentId)).id);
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
    await _dropOtherInvites(me.id, keep: team.id);
    // Saving the user goes last: it flips myTeamProvider, and the Team
    // screen swaps to the team view right after that.
    await _users.updateUser(me.copyWith(teamId: team.id));
    return team;
  }

  /// Finds the student behind a student ID and checks they can be invited:
  /// they exist, aren't a coordinator and aren't in a team yet. Pass
  /// [teamId] when inviting into an existing team to also catch "already
  /// in your team" and "already invited".
  ///
  /// The create form calls this when a chip is added, so the error shows
  /// right under the field.
  Future<AppUser> lookUpInvitee(String studentId, {String? teamId}) async {
    final id = studentId.trim();
    final user = await _users.findByStudentId(id);
    if (user == null) throw RepositoryException('No student with ID $id');
    if (user.isCoordinator) {
      throw const RepositoryException("Coordinators can't join teams");
    }
    if (teamId != null) {
      final team = await _team(teamId);
      if (team.hasMember(user.id)) {
        throw RepositoryException('${user.name} is already in your team');
      }
      if (team.isInvited(user.id)) {
        throw RepositoryException('${user.name} is already invited');
      }
    }
    if (user.hasTeam) {
      throw RepositoryException('${user.name} is already in a team');
    }
    return user;
  }

  /// Invites a student to the team by their student ID. Captain only, and
  /// only while the team has a free spot.
  Future<void> invite(String teamId, String studentId) async {
    final team = await _team(teamId);
    _requireCaptain(team);
    final user = await lookUpInvitee(studentId, teamId: teamId);
    if (team.spotsLeft <= 0) {
      throw const RepositoryException(
        'The team is full (${Team.maxSize} players with invites)',
      );
    }
    await _teams.updateTeam(
      team.copyWith(invitedIds: [...team.invitedIds, user.id]),
    );
  }

  /// Takes back an invite that wasn't answered yet. Captain only.
  Future<void> cancelInvite(String teamId, String userId) async {
    final team = await _team(teamId);
    _requireCaptain(team);
    await _teams.updateTeam(
      team.copyWith(
        invitedIds: team.invitedIds.where((id) => id != userId).toList(),
      ),
    );
  }

  /// The current user joins a team they were invited to. Their other
  /// invites are dropped.
  Future<void> acceptInvite(String teamId) async {
    final me = currentUserOrThrow(ref);
    final team = await _team(teamId);
    if (!team.isInvited(me.id)) {
      throw const RepositoryException('This invite is no longer valid');
    }
    if (me.hasTeam) {
      throw const RepositoryException(
        'Leave your current team before joining another one',
      );
    }
    await _teams.updateTeam(
      team.copyWith(
        memberIds: [...team.memberIds, me.id],
        invitedIds: team.invitedIds.where((id) => id != me.id).toList(),
      ),
    );
    await _dropOtherInvites(me.id, keep: teamId);
    await _users.updateUser(me.copyWith(teamId: teamId)); // last, see above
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

  /// Takes a member out of the team. Captain only, and the captain can't
  /// remove themselves (they use [leaveTeam]).
  Future<void> removeMember(String teamId, String userId) async {
    final team = await _team(teamId);
    _requireCaptain(team);
    if (team.isCaptain(userId)) {
      throw const RepositoryException(
        "You can't remove yourself, use Leave team",
      );
    }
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
  /// member becomes captain. If nobody is left, the team is deleted and its
  /// upcoming registrations are cancelled, so it doesn't hold a spot. A team
  /// that already played is kept (empty) so past results keep its name.
  /// The last player can't leave while the team is in a live game.
  Future<void> leaveTeam(String teamId) async {
    final me = currentUserOrThrow(ref);
    final team = await _team(teamId);
    if (!team.hasMember(me.id)) {
      throw const RepositoryException("You're not in this team");
    }
    final rest = team.memberIds.where((id) => id != me.id).toList();

    if (rest.isEmpty) {
      final games = (await ref.read(gamesProvider.future))
          .where((g) => g.isRegistered(teamId))
          .toList();
      if (games.any((g) => g.status == GameStatus.live)) {
        throw const RepositoryException(
          'Your team is in a live game. You can leave after it ends.',
        );
      }
      for (final g in games) {
        if (g.status == GameStatus.upcoming) {
          await _games.unregisterTeam(g.id, teamId);
        }
      }
      if (games.any((g) => g.status == GameStatus.finished)) {
        await _teams.updateTeam(
          team.copyWith(memberIds: const [], invitedIds: const []),
        );
      } else {
        await _teams.deleteTeam(teamId);
      }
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

  void _requireCaptain(Team team) {
    final me = currentUserOrThrow(ref);
    if (!team.isCaptain(me.id)) {
      throw const RepositoryException('Only the captain can do this');
    }
  }

  // Once someone is in a team, invites from other teams are just taking up
  // spots there. Each team is read again before saving so we don't write
  // back an old copy.
  Future<void> _dropOtherInvites(String userId, {required String keep}) async {
    final others = [
      for (final t in state.value ?? const <Team>[])
        if (t.id != keep && t.isInvited(userId)) t.id,
    ];
    for (final id in others) {
      final team = await _teams.getTeam(id);
      if (team == null) continue;
      await _teams.updateTeam(
        team.copyWith(
          invitedIds: team.invitedIds.where((i) => i != userId).toList(),
        ),
      );
    }
  }

  Future<Team> _team(String id) async {
    final team = await _teams.getTeam(id);
    if (team == null) throw const RepositoryException('Team not found');
    return team;
  }
}
