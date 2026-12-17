import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../auth/validators.dart';
import '../dashboard/wireframe_style.dart';
import 'student_id_field.dart';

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
                  '${team.memberIds.length} of ${Team.maxSize} players'
                  '${pending > 0 ? ' · $pending pending' : ''}',
                  style: text.bodyMedium?.copyWith(color: Wf.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const WfSectionLabel('Members'),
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
                    onRemove: amCaptain && id != me.id
                        ? () => _remove(context, ref, id, users[id])
                        : null,
                  ),
                for (final id in team.invitedIds)
                  _PersonTile(
                    user: users[id],
                    isMe: false,
                    badge: const WfBadge('Pending', onGrey: true),
                    onCancel: amCaptain
                        ? () => _cancelInvite(context, ref, id, users[id])
                        : null,
                  ),
              ],
            ),
          ),
        if (amCaptain) ...[
          const SizedBox(height: 8),
          const WfSectionLabel('Invite players'),
          if (team.spotsLeft > 0)
            _InviteMore(team: team)
          else
            Text(
              'The team is full (${Team.maxSize} players with invites).',
              style: text.bodyMedium?.copyWith(color: Wf.muted),
            ),
        ],
        const SizedBox(height: 32),
        WfButton(
          'Leave team',
          icon: Icons.logout,
          onPressed: me == null ? null : () => _leave(context, ref, users),
        ),
      ],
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
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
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
    this.onRemove,
    this.onCancel,
  });

  final AppUser? user;
  final bool isMe;
  final Widget badge;
  final VoidCallback? onRemove;
  final VoidCallback? onCancel;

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
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge,
          if (onRemove != null)
            IconButton(
              tooltip: 'Remove $name',
              icon: const Icon(Icons.person_remove_outlined),
              onPressed: onRemove,
            ),
          if (onCancel != null)
            IconButton(
              tooltip: 'Cancel invite for $name',
              icon: const Icon(Icons.close),
              onPressed: onCancel,
            ),
        ],
      ),
    );
  }
}
