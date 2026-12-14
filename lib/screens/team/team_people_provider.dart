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

// Teams that invited the current user.
final myInvitesProvider = Provider.autoDispose<List<Team>>((ref) {
  final me = ref.watch(authProvider).value;
  if (me == null) return const [];
  final teams = ref.watch(teamsProvider).value ?? const <Team>[];
  return teams.where((t) => t.isInvited(me.id)).toList();
});
