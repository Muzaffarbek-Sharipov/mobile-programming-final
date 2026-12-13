import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';

// Members and invited users of a team, by user id. Reloads when the team
// changes (someone accepts, leaves, gets invited).
final teamPeopleProvider = FutureProvider.autoDispose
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

// Server-side checks for a student ID before it's invited: does the student
// exist and are they free. Pass [team] when inviting into an existing team.
// Returns an error message, or null if ok.
Future<String?> inviteeProblem(
  WidgetRef ref,
  String studentId, {
  Team? team,
}) async {
  final user = await ref
      .read(authRepositoryProvider)
      .findByStudentId(studentId);
  if (user == null) return 'No student with ID $studentId';
  if (user.isCoordinator) return "Coordinators can't join teams";
  if (team != null && team.hasMember(user.id)) {
    return '${user.name} is already in your team';
  }
  if (team != null && team.isInvited(user.id)) {
    return '${user.name} is already invited';
  }
  if (user.hasTeam) return '${user.name} is already in a team';
  return null;
}

// Teams that invited the current user.
final myInvitesProvider = Provider.autoDispose<List<Team>>((ref) {
  final me = ref.watch(authProvider).value;
  if (me == null) return const [];
  final teams = ref.watch(teamsProvider).value ?? const <Team>[];
  return teams.where((t) => t.isInvited(me.id)).toList();
});
