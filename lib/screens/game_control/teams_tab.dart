import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/state_views.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import 'control_widgets.dart';
import 'game_control_screen.dart';

/// Teams tab of Game Control (wireframe C3): registration count, search and
/// one expandable row per registered team with its members. Remove team asks
/// first, then calls `gamesProvider.removeTeam`.
class TeamsTab extends ConsumerStatefulWidget {
  const TeamsTab({super.key, required this.game});

  final Game game;

  @override
  ConsumerState<TeamsTab> createState() => _TeamsTabState();
}

class _TeamsTabState extends ConsumerState<TeamsTab> {
  static final _closes = DateFormat('d MMM');
  String _query = '';

  bool _matches(Team team, Map<String, AppUser> members) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return team.name.toLowerCase().contains(q) ||
        members.values.any(
          (m) => m.name.toLowerCase().contains(q) || m.studentId.contains(q),
        );
  }

  Future<void> _remove(Team team) async {
    final game = widget.game;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => WfTheme(
        child: AlertDialog(
          scrollable: true,
          title: Text('Remove ${team.name}?'),
          content: Text(
            game.status == GameStatus.live
                ? 'The team leaves "${game.title}" and its scores are no '
                      'longer counted.'
                : 'The team loses its spot in "${game.title}". The captain '
                      'can register again while registration is open.',
          ),
          actions: dialogActions(
            confirm: 'Remove',
            danger: true,
            onCancel: () => Navigator.pop(dialogContext, false),
            onConfirm: () => Navigator.pop(dialogContext, true),
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await ref.read(gamesProvider.notifier).removeTeam(game.id, team.id);
      if (mounted) showDone(context, '${team.name} removed');
    } catch (e) {
      if (mounted) showActionError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final game = widget.game;
    final upcoming = game.status == GameStatus.upcoming;
    final canRemove = game.status != GameStatus.finished;
    final teamsById = watchTeamsById(ref);
    final count = game.registeredTeamIds.length;

    final rows = <(int, Team, Map<String, AppUser>)>[];
    for (final (i, id) in game.registeredTeamIds.indexed) {
      final team = teamsById[id];
      if (team == null) continue;
      final members =
          ref.watch(teamMembersProvider(team.id)).value ??
          const <String, AppUser>{};
      if (_matches(team, members)) rows.add((i + 1, team, members));
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Wf.s4),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Wf.s4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              GameControlTab.teams.title,
                              style: text.labelLarge?.copyWith(color: Wf.muted),
                            ),
                          ),
                          if (upcoming)
                            WfBadge(
                              game.isRegistrationOpen
                                  ? 'Closes ${_closes.format(game.regDeadline)}'
                                  : 'Closed',
                            ),
                        ],
                      ),
                      const SizedBox(height: Wf.s1),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$count',
                            style: text.displaySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: Wf.s2),
                          Expanded(
                            child: Text(
                              '/ ${game.teamLimit} teams',
                              style: text.titleMedium?.copyWith(
                                color: Wf.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Wf.s3),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            end: game.teamLimit == 0
                                ? 0
                                : (count / game.teamLimit).clamp(0.0, 1.0),
                          ),
                          duration: Wf.motion(context, Wf.slow),
                          curve: Wf.curve,
                          builder: (_, v, _) =>
                              LinearProgressIndicator(value: v, minHeight: 8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Wf.s3),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search team or student',
                  prefixIcon: Icon(Icons.search_rounded, color: Wf.muted),
                ),
              ),
              const SizedBox(height: Wf.s3),
              if (rows.isEmpty)
                SizedBox(
                  height: 300,
                  child: _query.isEmpty
                      ? const EmptyState(
                          icon: Icons.groups_rounded,
                          art: WfArtwork.team,
                          message: 'No teams registered yet',
                        )
                      : const EmptyState(
                          icon: Icons.search_off_rounded,
                          art: WfArtwork.search,
                          message: 'No matches',
                        ),
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (i, (number, team, members))
                          in rows.indexed) ...[
                        if (i > 0) const Divider(),
                        _TeamRow(
                          key: ValueKey(team.id),
                          number: number,
                          team: team,
                          members: members,
                          initiallyExpanded: number == 1,
                          onRemove: canRemove ? () => _remove(team) : null,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        WfBottomBar(
          child: WfButtonRow(
            children: [
              WfButton(
                'Export list',
                onPressed: () => showComingSoon(context, 'Export'),
              ),
              WfButton(
                'Add team',
                primary: true,
                onPressed: upcoming
                    ? () => showComingSoon(context, 'Adding teams')
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TeamRow extends StatelessWidget {
  const _TeamRow({
    super.key,
    required this.number,
    required this.team,
    required this.members,
    required this.initiallyExpanded,
    required this.onRemove,
  });

  final int number;
  final Team team;

  /// Members by user id, empty while loading.
  final Map<String, AppUser> members;
  final bool initiallyExpanded;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: Wf.muted);
    final captain = members[team.captainId]?.name ?? 'Captain';
    // Captain first, then the rest in team order.
    final people = [
      for (final id in [
        team.captainId,
        ...team.memberIds.where((id) => id != team.captainId),
      ])
        ?members[id],
    ];

    return ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: Wf.lapis,
      collapsedIconColor: Wf.muted,
      tilePadding: const EdgeInsets.symmetric(
        horizontal: Wf.s4,
        vertical: Wf.s1,
      ),
      // Registration order, in the same tile as other rows' icons.
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Wf.lapisSoft,
          borderRadius: BorderRadius.circular(Wf.radiusSm + 2),
        ),
        child: Text(
          '$number',
          style: text.titleSmall?.copyWith(
            color: Wf.lapis,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      title: Text(
        team.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '$captain · ${plural(team.memberIds.length, 'member')}',
        style: muted,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(72, 0, Wf.s4, Wf.s3),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (people.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Wf.s2),
            child: LinearProgressIndicator(),
          ),
        for (final person in people)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Wf.s1 + 2),
            // Name on top, contact under it: long phone numbers used to
            // cut the name off.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        person.name,
                        style: text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (person.id == team.captainId) ...[
                      const SizedBox(width: Wf.s2),
                      const WfBadge('Captain'),
                    ],
                  ],
                ),
                Text(person.contact, style: muted),
              ],
            ),
          ),
        if (onRemove != null) ...[
          const SizedBox(height: Wf.s1),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Wf.danger,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: Wf.s3),
            ),
            onPressed: onRemove,
            child: const Text('Remove team'),
          ),
        ],
      ],
    );
  }
}
