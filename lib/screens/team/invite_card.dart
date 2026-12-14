import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';
import 'team_people_provider.dart';

class InviteCard extends ConsumerStatefulWidget {
  const InviteCard({
    super.key,
    required this.team,
    this.fromRegistration = false,
  });

  final Team team;
  final bool fromRegistration;

  @override
  ConsumerState<InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends ConsumerState<InviteCard> {
  var _busy = false;

  Future<void> _answer({required bool accept}) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final teams = ref.read(teamsProvider.notifier);
    final myId = ref.read(authProvider).value?.id;
    final team = widget.team;
    final fromRegistration = widget.fromRegistration;

    // After accepting, the screen swaps to the team view and this card is
    // gone, so nothing below the await may touch ref or widget.
    try {
      if (accept) {
        await teams.acceptInvite(team.id);
        messenger.showSnackBar(
          SnackBar(content: Text('You joined ${team.name}')),
        );
        if (fromRegistration) {
          navigator.pop(
            team.copyWith(
              memberIds: [...team.memberIds, ?myId],
              invitedIds: team.invitedIds.where((id) => id != myId).toList(),
            ),
          );
        }
      } else {
        await teams.declineInvite(team.id);
      }
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final team = widget.team;
    final users = ref.watch(teamPeopleProvider(team.id)).value;
    final captain = users?[team.captainId]?.name;
    final members = '${team.memberIds.length} members';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WfBadge('Team invite', dark: true),
            const SizedBox(height: 12),
            Text(
              team.name,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              captain == null ? members : 'Captain: $captain · $members',
              style: text.bodyMedium?.copyWith(color: Wf.muted),
            ),
            const SizedBox(height: 16),
            WfButtonRow(
              children: [
                WfButton(
                  'Decline',
                  onPressed: _busy ? null : () => _answer(accept: false),
                ),
                WfButton(
                  'Accept',
                  primary: true,
                  onPressed: _busy ? null : () => _answer(accept: true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
