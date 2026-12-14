import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

// Checks a student ID before it's invited. Pass [team] when inviting into an
// existing team. Returns an error message, or null if ok. The checks live in
// TeamsNotifier.lookUpInvitee so invite() and this always agree.
Future<String?> inviteeProblem(
  WidgetRef ref,
  String studentId, {
  Team? team,
}) async {
  try {
    await ref
        .read(teamsProvider.notifier)
        .lookUpInvitee(studentId, teamId: team?.id);
    return null;
  } on RepositoryException catch (e) {
    return e.message;
  }
}

// Teams that invited the current user.
final myInvitesProvider = Provider.autoDispose<List<Team>>((ref) {
  final me = ref.watch(authProvider).value;
  if (me == null) return const [];
  final teams = ref.watch(teamsProvider).value ?? const <Team>[];
  return teams.where((t) => t.isInvited(me.id)).toList();
});
