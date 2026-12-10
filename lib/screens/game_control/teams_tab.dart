import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard/sample_games.dart';
import '../dashboard/wireframe_style.dart';

/// Teams tab of Game Control (wireframe C3): registration count, search and
/// one expandable row per registered team with its members.
class TeamsTab extends StatefulWidget {
  const TeamsTab({super.key, required this.game});

  final SampleGame game;

  @override
  State<TeamsTab> createState() => _TeamsTabState();
}

class _TeamsTabState extends State<TeamsTab> {
  static final _closes = DateFormat('d MMM');
  String _query = '';

  bool _matches(SampleTeam team) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return team.name.toLowerCase().contains(q) ||
        team.members.any((m) => m.name.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final game = widget.game;
    final upcoming = game.status == SampleStatus.upcoming;
    final teams = [
      for (final (i, id) in game.registeredTeamIds.indexed)
        if (sampleTeamById(id) case final team? when _matches(team))
          (i + 1, team),
    ];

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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '${game.registeredCount}',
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
                              'Closes ${_closes.format(game.regDeadline)}',
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: game.teamLimit == 0
                              ? 0
                              : game.registeredCount / game.teamLimit,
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
              if (teams.isEmpty)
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
                      for (final (number, team) in teams)
                        _TeamRow(
                          number: number,
                          team: team,
                          canRemove: upcoming,
                          initiallyExpanded: number == 1,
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
    required this.number,
    required this.team,
    required this.canRemove,
    required this.initiallyExpanded,
  });

  final int number;
  final SampleTeam team;
  final bool canRemove;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: Wf.muted);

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
        '${team.captain.name} · ${team.members.length} members',
        style: muted,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(76, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final member in team.members)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    member.name,
                    style: text.bodyLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(member.contact, style: muted),
              ],
            ),
          ),
        if (canRemove) ...[
          const SizedBox(height: 8),
          WfButton(
            'Remove team',
            onPressed: () => showComingSoon(context, 'Removing teams'),
          ),
        ],
      ],
    );
  }
}
