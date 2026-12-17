import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';

/// Opens the "Confirm registration" sheet (wireframe S4).
/// Returns true when the captain taps Confirm.
Future<bool> showConfirmRegistrationSheet(
  BuildContext context, {
  required Game game,
  required Team team,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => WfTheme(
      child: ConfirmRegistrationSheet(game: game, team: team),
    ),
  );
  return confirmed ?? false;
}

class ConfirmRegistrationSheet extends ConsumerWidget {
  const ConfirmRegistrationSheet({
    super.key,
    required this.game,
    required this.team,
  });

  final Game game;
  final Team team;

  static final _date = DateFormat('d MMM · HH:mm');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final meId = ref.watch(authProvider).value?.id;
    final people = ref.watch(teamMembersProvider(team.id)).value ?? const {};

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Wf.s5, 0, Wf.s5, Wf.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirm registration',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: Wf.s1),
            Text(
              '${game.title} · ${_date.format(game.startTime)}',
              style: text.bodyMedium?.copyWith(color: Wf.muted),
            ),
            const SizedBox(height: Wf.s5),
            Container(
              padding: const EdgeInsets.fromLTRB(Wf.s4, Wf.s4, Wf.s4, Wf.s2),
              decoration: BoxDecoration(
                color: Wf.fillLight,
                borderRadius: BorderRadius.circular(Wf.radius),
                border: Border.all(color: Wf.line),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          team.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: Wf.s2),
                      WfBadge(
                        '${game.registeredTeamIds.length} / ${game.teamLimit}',
                        onGrey: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: Wf.s2),
                  const Divider(height: 1),
                  const SizedBox(height: Wf.s1),
                  for (final id in team.memberIds)
                    _MemberRow(
                      name: people[id]?.name ?? '…',
                      isMe: id == meId,
                      isCaptain: team.isCaptain(id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Wf.s6),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: WfButton(
                    'Cancel',
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                const SizedBox(width: Wf.s2),
                Expanded(
                  flex: 3,
                  child: WfButton(
                    'Confirm registration',
                    primary: true,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.isMe,
    required this.isCaptain,
  });

  final String name;
  final bool isMe;
  final bool isCaptain;

  String get _initials => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: isMe ? Wf.lapisSoft : Wf.card,
            foregroundColor: isMe ? Wf.lapis : Wf.ink,
            child: Text(
              isMe ? 'You' : _initials,
              style: text.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isMe ? Wf.lapis : Wf.ink,
              ),
            ),
          ),
          const SizedBox(width: Wf.s3),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge,
            ),
          ),
          if (isCaptain) ...[
            const SizedBox(width: Wf.s2),
            const WfBadge('Captain', dark: true),
          ],
        ],
      ),
    );
  }
}
