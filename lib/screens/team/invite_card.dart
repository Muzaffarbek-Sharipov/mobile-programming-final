import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import 'initials_avatar.dart';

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
    final users = ref.watch(teamMembersProvider(team.id)).value;
    final captain = users?[team.captainId]?.name;
    final members = plural(team.memberIds.length, 'member');

    return Card(
      // a blue edge so the invite stands out from the plain form below
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Wf.radius),
        side: BorderSide(color: Wf.lapis.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Wf.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InitialsAvatar(team.name, size: 48, square: true),
                const SizedBox(width: Wf.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WfBadge('Team invite', dark: true),
                      const SizedBox(height: Wf.s2),
                      Text(team.name, style: text.titleLarge),
                      const SizedBox(height: Wf.s1),
                      Text(
                        captain == null
                            ? members
                            : 'Captain: $captain · $members',
                        style: text.bodyMedium?.copyWith(color: Wf.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Wf.s4),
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
