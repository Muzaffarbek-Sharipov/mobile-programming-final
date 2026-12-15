import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';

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
          title: Text('Remove ${team.name}?'),
          content: Text(
            game.status == GameStatus.live
                ? 'The team leaves "${game.title}" and its scores are no '
                      'longer counted.'
                : 'The team loses its spot in "${game.title}". The captain '
                      'can register again while registration is open.',
          ),
          actions: [
            WfButtonRow(
              children: [
                WfButton(
                  'Cancel',
                  onPressed: () => Navigator.pop(dialogContext, false),
                ),
                WfButton(
                  'Remove',
                  primary: true,
                  onPressed: () => Navigator.pop(dialogContext, true),
                ),
              ],
            ),
          ],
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
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            '${game.registeredTeamIds.length}',
                            style: text.displaySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '/ ${game.teamLimit} teams',
                              style: text.titleMedium?.copyWith(
                                color: Wf.muted,
                              ),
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
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: game.teamLimit == 0
                              ? 0
                              : (game.registeredTeamIds.length / game.teamLimit)
                                    .clamp(0.0, 1.0),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search team or student',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    _query.isEmpty ? 'No teams registered yet' : 'No matches',
                    textAlign: TextAlign.center,
                    style: text.titleMedium,
                  ),
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (number, team, members) in rows)
                        _TeamRow(
                          key: ValueKey(team.id),
                          number: number,
                          team: team,
                          members: members,
                          initiallyExpanded: number == 1,
                          onRemove: canRemove ? () => _remove(team) : null,
                        ),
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
      iconColor: Wf.ink,
      collapsedIconColor: Wf.ink,
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: Wf.fill,
        foregroundColor: Wf.ink,
        child: Text('$number', style: text.titleSmall),
      ),
      title: Text(
        team.name,
        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '$captain · ${team.memberIds.length} members',
        style: muted,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(76, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (people.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: LinearProgressIndicator(),
          ),
        for (final person in people)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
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
                        style: text.bodyLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (person.id == team.captainId) ...[
                      const SizedBox(width: 8),
                      const WfBadge('Captain'),
                    ],
                  ],
                ),
                Text(person.contact, style: muted),
              ],
            ),
          ),
        if (onRemove != null) ...[
          const SizedBox(height: 8),
          WfButton('Remove team', onPressed: onRemove),
        ],
      ],
    );
  }
}
