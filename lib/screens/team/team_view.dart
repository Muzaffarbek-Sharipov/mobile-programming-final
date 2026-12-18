import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../auth/validators.dart';
import '../dashboard/wireframe_style.dart';
import '../profile/danger_button.dart';
import 'initials_avatar.dart';
import 'student_id_field.dart';
import 'team_seats.dart';

class TeamView extends ConsumerWidget {
  const TeamView({super.key, required this.team});

  final Team team;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final me = ref.watch(authProvider).value;
    final people = ref.watch(teamMembersProvider(team.id));
    // keeps games loaded: leaving checks which games the team is in
    ref.watch(gamesProvider);
    final users = people.value ?? const <String, AppUser>{};
    final pending = team.invitedIds.length;
    final amCaptain = me != null && team.isCaptain(me.id);

    final spots = team.spotsLeft;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Wf.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WfReveal(
            child: WfHero(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialsAvatar(team.name, size: 56, square: true),
                      const SizedBox(width: Wf.s4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              team.name,
                              style: text.headlineSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: Wf.s1),
                            Text(
                              '${team.memberIds.length} of ${Team.maxSize} players'
                              '${pending > 0 ? ' · $pending pending' : ''}',
                              style: text.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Wf.s5),
                  TeamSeats(
                    taken: team.memberIds.length,
                    pending: pending,
                    onDark: true,
                  ),
                  const SizedBox(height: Wf.s2),
                  Text(
                    switch (spots) {
                      0 => 'No spots left',
                      1 => '1 spot left',
                      _ => '$spots spots left',
                    },
                    style: text.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Wf.s2),
          const WfSectionLabel('Members'),
          if (people.isLoading && users.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Wf.s6),
              child: Center(child: CircularProgressIndicator.adaptive()),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Wf.s1),
                child: Column(
                  children: [
                    for (final id in team.memberIds)
                      _PersonTile(
                        user: users[id],
                        isMe: id == me?.id,
                        captain: team.isCaptain(id),
                        badge: team.isCaptain(id)
                            ? const WfBadge('Captain', dark: true)
                            : const WfBadge('Accepted'),
                        onRemove: amCaptain && id != me.id
                            ? () => _remove(context, ref, id, users[id])
                            : null,
                      ),
                    if (team.invitedIds.isNotEmpty)
                      const Divider(indent: Wf.s4, endIndent: Wf.s4),
                    for (final id in team.invitedIds)
                      _PersonTile(
                        user: users[id],
                        isMe: false,
                        pending: true,
                        badge: const WfBadge('Pending'),
                        onCancel: amCaptain
                            ? () => _cancelInvite(context, ref, id, users[id])
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          if (amCaptain) ...[
            const SizedBox(height: Wf.s2),
            const WfSectionLabel('Invite players'),
            if (spots > 0)
              _InviteMore(team: team)
            else
              WfNote(
                'The team is full (${Team.maxSize} players with invites).',
              ),
          ],
          const SizedBox(height: Wf.s8),
          DangerButton(
            'Leave team',
            onPressed: me == null ? null : () => _leave(context, ref, users),
          ),
          const SizedBox(height: Wf.s2),
        ],
      ),
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    String userId,
    AppUser? user,
  ) async {
    final name = user?.name ?? 'this player';
    final ok = await _confirm(
      context,
      title: 'Remove $name?',
      message: 'They will need a new invite to join again.',
      action: 'Remove',
    );
    if (!ok || !context.mounted) return;
    await _run(
      context,
      () => ref.read(teamsProvider.notifier).removeMember(team.id, userId),
    );
  }

  Future<void> _cancelInvite(
    BuildContext context,
    WidgetRef ref,
    String userId,
    AppUser? user,
  ) async {
    final name = user?.name ?? 'this player';
    final ok = await _confirm(
      context,
      title: 'Cancel the invite for $name?',
      message: 'Their spot opens up for someone else.',
      action: 'Cancel invite',
      dismiss: 'Keep',
    );
    if (!ok || !context.mounted) return;
    await _run(
      context,
      () => ref.read(teamsProvider.notifier).cancelInvite(team.id, userId),
    );
  }

  Future<void> _leave(
    BuildContext context,
    WidgetRef ref,
    Map<String, AppUser> users,
  ) async {
    final me = ref.read(authProvider).value!;
    final others = team.memberIds.where((id) => id != me.id).toList();
    final String message;
    if (others.isEmpty) {
      final games = [
        for (final g in ref.read(gamesProvider).value ?? const <Game>[])
          if (g.isRegistered(team.id)) g,
      ];
      final upcoming = [
        for (final g in games)
          if (g.status == GameStatus.upcoming) g.title,
      ];
      // a team that already played is kept for past results, see leaveTeam
      final played = games.any((g) => g.status == GameStatus.finished);
      message =
          "You're the last player, so the team will be "
          '${played ? 'closed. Its past results stay.' : 'deleted.'}'
          '${upcoming.isEmpty ? '' : ' Its registration for '
                    '${upcoming.join(', ')} will be cancelled.'}';
    } else if (team.isCaptain(me.id)) {
      final next = users[others.first]?.name ?? 'the next player';
      message = '$next becomes the captain.';
    } else {
      message = 'You can join another team or create your own.';
    }

    final ok = await _confirm(
      context,
      title: 'Leave ${team.name}?',
      message: message,
      action: 'Leave',
    );
    if (!ok || !context.mounted) return;
    await _run(
      context,
      () => ref.read(teamsProvider.notifier).leaveTeam(team.id),
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String dismiss = 'Cancel',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(dismiss),
        ),
        // every confirm here removes someone or ends something
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: Wf.danger,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 44),
          ),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Future<void> _run(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
  } on RepositoryException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  }
}

class _InviteMore extends ConsumerStatefulWidget {
  const _InviteMore({required this.team});

  final Team team;

  @override
  ConsumerState<_InviteMore> createState() => _InviteMoreState();
}

class _InviteMoreState extends ConsumerState<_InviteMore> {
  final _studentId = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _studentId.dispose();
    super.dispose();
  }

  String? _problem(String id) {
    final error = Validators.studentId(id);
    if (error != null) return error;
    if (id == ref.read(authProvider).value?.studentId) {
      return "That's you, you're in the team already";
    }
    return null;
  }

  Future<void> _invite() async {
    final id = _studentId.text.trim();
    setState(() => _busy = true);
    var error = _problem(id);
    if (error == null) {
      try {
        await ref.read(teamsProvider.notifier).invite(widget.team.id, id);
      } on RepositoryException catch (e) {
        error = e.message;
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (error == null) _studentId.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return StudentIdField(
      controller: _studentId,
      error: _error,
      busy: _busy,
      onAdd: _invite,
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.user,
    required this.isMe,
    required this.badge,
    this.captain = false,
    this.pending = false,
    this.onRemove,
    this.onCancel,
  });

  final AppUser? user;
  final bool isMe;
  final Widget badge;
  final bool captain;
  final bool pending;
  final VoidCallback? onRemove;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = user?.name ?? '…';
    final action = onRemove ?? onCancel;

    return ListTile(
      contentPadding: const EdgeInsets.only(left: Wf.s4, right: Wf.s1),
      minVerticalPadding: Wf.s3,
      leading: InitialsAvatar(
        name,
        ring: captain ? Wf.gold : null,
        faded: pending,
      ),
      title: Text(
        isMe ? '$name (you)' : name,
        style: text.titleMedium?.copyWith(color: pending ? Wf.muted : Wf.ink),
      ),
      // badge sits under the name so the trailing slot only holds the action
      subtitle: Padding(
        padding: const EdgeInsets.only(top: Wf.s1),
        child: Wrap(
          spacing: Wf.s2,
          runSpacing: Wf.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (user?.studentId case final id? when id.isNotEmpty) Text(id),
            badge,
          ],
        ),
      ),
      trailing: action == null
          ? null
          : IconButton(
              tooltip: onRemove != null
                  ? 'Remove $name'
                  : 'Cancel invite for $name',
              color: Wf.muted,
              icon: Icon(
                onRemove != null
                    ? Icons.person_remove_outlined
                    : Icons.close_rounded,
              ),
              onPressed: action,
            ),
    );
  }
}
