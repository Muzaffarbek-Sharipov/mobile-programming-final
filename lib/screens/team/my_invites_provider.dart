import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';

// Teams that invited the current user.
final myInvitesProvider = Provider.autoDispose<List<Team>>((ref) {
  final me = ref.watch(authProvider).value;
  if (me == null) return const [];
  final teams = ref.watch(teamsProvider).value ?? const <Team>[];
  return teams.where((t) => t.isInvited(me.id)).toList();
});
