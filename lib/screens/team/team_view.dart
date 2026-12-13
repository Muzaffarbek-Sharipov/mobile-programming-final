import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';
import 'team_people_provider.dart';

const maxTeamSize = 6;

class TeamView extends ConsumerWidget {
  const TeamView({super.key, required this.team});

  final Team team;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final me = ref.watch(authProvider).value;
    final people = ref.watch(teamPeopleProvider(team.id));
    final users = people.value ?? const <String, AppUser>{};
    final pending = team.invitedIds.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.name,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${team.memberIds.length} of $maxTeamSize players'
                  '${pending > 0 ? ' · $pending pending' : ''}',
                  style: text.bodyMedium?.copyWith(color: Wf.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Members', style: text.titleMedium),
        const SizedBox(height: 8),
        if (people.isLoading && users.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final id in team.memberIds)
                  _PersonTile(
                    user: users[id],
                    isMe: id == me?.id,
                    badge: team.isCaptain(id)
                        ? const WfBadge('Captain', dark: true)
                        : const WfBadge('Accepted'),
                  ),
                for (final id in team.invitedIds)
                  _PersonTile(
                    user: users[id],
                    isMe: false,
                    badge: const WfBadge('Pending', onGrey: true),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.user,
    required this.isMe,
    required this.badge,
  });

  final AppUser? user;
  final bool isMe;
  final Widget badge;

  @override
  Widget build(BuildContext context) {
    final name = user?.name ?? '…';
    final initials = name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0])
        .join()
        .toUpperCase();

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Wf.fill,
        foregroundColor: Wf.ink,
        child: Text(initials),
      ),
      title: Text(isMe ? '$name (you)' : name),
      subtitle: Text(user?.studentId ?? ''),
      trailing: badge,
    );
  }
}
