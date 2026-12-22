import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../game_control/end_game_dialog.dart';
import '../game_control/game_control_screen.dart';
import 'coordinator_data.dart';
import 'manage_game_sheet.dart';
import 'wireframe_style.dart';

final _date = DateFormat('d MMM');
final _dateTime = DateFormat('d MMM · HH:mm');
final _time = DateFormat('HH:mm');

/// One game in the coordinator Dashboard list (wireframe C1).
///
/// Upcoming: date, place, registrations "12 / 20" and Teams / Questions /
/// Start. Live: the screen's hero card with round, teams, leader and the
/// scoring actions. Finished: winner and Results / Questions / Duplicate.
class GameTile extends ConsumerWidget {
  const GameTile({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (game.status == GameStatus.live) return _LiveHero(game: game);

    final text = Theme.of(context).textTheme;
    final noQuestions =
        game.status == GameStatus.finished &&
        watchQuestionsFor(ref, game.id).isEmpty;

    return Card(
      color: noQuestions ? Wf.fillLight : Wf.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => GameControlScreen.open(context, game.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Wf.s4, Wf.s1, Wf.s1, Wf.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: noQuestions
                          ? const WfBadge('No questions', onGrey: true)
                          : GameStatusBadge(game: game),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Manage game',
                    color: Wf.muted,
                    icon: const Icon(Icons.more_vert_rounded),
                    onPressed: () => showManageGameSheet(context, game),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: Wf.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      game.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: Wf.s3),
                    switch (game.status) {
                      GameStatus.finished when noQuestions => _NoQuestionsBody(
                        game: game,
                      ),
                      GameStatus.finished => _FinishedBody(game: game),
                      _ => _UpcomingBody(game: game),
                    },
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Coordinator wording of a game's state: REGISTRATION OPEN / CLOSED, FULL,
/// LIVE or FINISHED.
class GameStatusBadge extends StatelessWidget {
  const GameStatusBadge({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) => switch (game.status) {
    GameStatus.upcoming when game.isFull => const WfBadge('Full', dark: true),
    GameStatus.upcoming when !game.isRegistrationOpen => const WfBadge(
      'Registration closed',
    ),
    GameStatus.upcoming => const WfBadge('Registration open'),
    GameStatus.live => const WfBadge('Live', dark: true),
    GameStatus.finished => const WfBadge('Finished'),
  };
}

/// Icon tile plus one line of info, so date, place and teams line up.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    this.label,
    this.child,
    this.color = Wf.lapis,
    this.background = Wf.lapisSoft,
  });

  final IconData icon;
  final String? label;
  final Widget? child;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        WfIconTile(icon, size: 36, color: color, background: background),
        const SizedBox(width: Wf.s3),
        Expanded(
          child:
              child ??
              Text(
                label ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
        ),
      ],
    );
  }
}

/// Buttons in one row when they fit, otherwise [lead] on its own row with
/// the rest under it, so labels never get cut on narrow phones.
class _Actions extends StatelessWidget {
  const _Actions({required this.children, this.lead = 0});

  final List<Widget> children;
  final int lead;

  @override
  Widget build(BuildContext context) {
    final needed = MediaQuery.textScalerOf(context).scale(300);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= needed) {
          return WfButtonRow(children: children);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            children[lead],
            const SizedBox(height: Wf.s2),
            WfButtonRow(
              children: [
                for (final (i, c) in children.indexed)
                  if (i != lead) c,
              ],
            ),
          ],
        );
      },
    );
  }
}

class _UpcomingBody extends StatelessWidget {
  const _UpcomingBody({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoRow(
          icon: Icons.event_rounded,
          label: _dateTime.format(game.startTime),
        ),
        const SizedBox(height: Wf.s2),
        _InfoRow(icon: Icons.place_rounded, label: game.place),
        const SizedBox(height: Wf.s2),
        _InfoRow(
          icon: Icons.groups_rounded,
          child: WfProgress(
            value: game.registeredTeamIds.length,
            max: game.teamLimit,
          ),
        ),
        if (!game.isFull) ...[
          const SizedBox(height: Wf.s4),
          _Actions(
            lead: 2,
            children: [
              WfButton(
                'Teams',
                onPressed: () => GameControlScreen.open(
                  context,
                  game.id,
                  tab: GameControlTab.teams,
                ),
              ),
              WfButton(
                'Questions',
                onPressed: () => GameControlScreen.open(
                  context,
                  game.id,
                  tab: GameControlTab.questions,
                ),
              ),
              WfButton(
                'Start',
                primary: true,
                onPressed: () => GameControlScreen.open(
                  context,
                  game.id,
                  tab: GameControlTab.scoring,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The live game, drawn as the Dashboard's one hero card.
class _LiveHero extends ConsumerWidget {
  const _LiveHero({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final soft = Colors.white.withValues(alpha: 0.72);
    final board = ref.watch(leaderboardProvider(game.id));
    final leader = board.isEmpty || board.first.total == 0
        ? '—'
        : board.first.teamName;

    return WfHero(
      onTap: () => GameControlScreen.open(context, game.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GameStatusBadge(game: game),
          ),
          const SizedBox(height: Wf.s3),
          Text(
            game.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: Wf.s1),
          Text(
            'Started ${_time.format(game.startTime)} · ${game.place}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(color: soft),
          ),
          const SizedBox(height: Wf.s4),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Wf.s4,
              vertical: Wf.s3,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(Wf.radiusMd),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 4,
                  child: _Stat(
                    label: 'Round',
                    value: '${game.currentRound} / ${game.roundCount}',
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: _Stat(
                    label: 'Teams',
                    value: '${game.registeredTeamIds.length}',
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: _Stat(label: 'Leader', value: leader, small: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: Wf.s4),
          WfButton(
            'Open scoring',
            primary: true,
            onPressed: () => GameControlScreen.open(
              context,
              game.id,
              tab: GameControlTab.scoring,
            ),
          ),
          const SizedBox(height: Wf.s2),
          WfButtonRow(
            children: [
              WfButton(
                'Leaderboard',
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.game,
                  arguments: game.id,
                ),
              ),
              WfPressable(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Wf.dangerSoft,
                    foregroundColor: Wf.danger,
                    padding: const EdgeInsets.symmetric(horizontal: Wf.s3),
                  ),
                  onPressed: () => showEndGameDialog(context, game),
                  child: const Text(
                    'End game',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Number with a small label above it, white on the hero.
class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.small = false});

  final String label;
  final String value;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          style: text.labelMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.65),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: Wf.s1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: small
              ? text.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                )
              : text.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
        ),
      ],
    );
  }
}

class _FinishedBody extends ConsumerWidget {
  const _FinishedBody({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final board = ref.watch(leaderboardProvider(game.id));
    // Teams tied for first all share the win.
    final winners = [
      for (final e in board)
        if (e.rank == 1 && e.total > 0) e.teamName,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoRow(
          icon: Icons.event_rounded,
          label:
              '${_date.format(game.startTime)} · '
              '${plural(game.registeredTeamIds.length, 'team')}',
        ),
        const SizedBox(height: Wf.s2),
        _InfoRow(
          icon: Icons.emoji_events_rounded,
          color: Wf.gold,
          background: Wf.goldSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Winner',
                style: text.labelMedium?.copyWith(color: Wf.muted),
              ),
              Text(
                winners.isEmpty ? 'No scores' : winners.join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: Wf.s4),
        _Actions(
          children: [
            WfButton(
              'Results',
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.game,
                arguments: game.id,
              ),
            ),
            WfButton(
              'Questions',
              onPressed: () => GameControlScreen.open(
                context,
                game.id,
                tab: GameControlTab.questions,
              ),
            ),
            WfButton(
              'Duplicate',
              onPressed: () => showComingSoon(context, 'Duplicating games'),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoQuestionsBody extends StatelessWidget {
  const _NoQuestionsBody({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoRow(
          icon: Icons.event_rounded,
          color: Wf.muted,
          background: Wf.card,
          label:
              '${_date.format(game.startTime)} · '
              '${plural(game.registeredTeamIds.length, 'team')}',
        ),
        const SizedBox(height: Wf.s2),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: Wf.s2),
              textStyle: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            onPressed: () => GameControlScreen.open(
              context,
              game.id,
              tab: GameControlTab.questions,
            ),
            child: const Text('Add questions to Past Questions'),
          ),
        ),
      ],
    );
  }
}
