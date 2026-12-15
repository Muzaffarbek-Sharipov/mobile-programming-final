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

/// One game in the coordinator Dashboard list (wireframe C1).
///
/// Upcoming: date, place, status, registrations "12 / 20" and
/// Teams / Questions / Start. Live: round, teams, leader and the scoring
/// actions. Finished: winner and Results / Questions / Duplicate.
class GameTile extends ConsumerWidget {
  const GameTile({super.key, required this.game});

  final Game game;

  static final _date = DateFormat('d MMM');
  static final _dateTime = DateFormat('d MMM · HH:mm');
  static final _time = DateFormat('HH:mm');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noQuestions =
        game.status == GameStatus.finished &&
        watchQuestionsFor(ref, game.id).isEmpty;

    final subtitle = switch (game.status) {
      GameStatus.upcoming =>
        '${_dateTime.format(game.startTime)} · ${game.place}',
      GameStatus.live =>
        'Started ${_time.format(game.startTime)} · ${game.place}',
      GameStatus.finished =>
        '${_date.format(game.startTime)} · '
            '${game.registeredTeamIds.length} teams',
    };

    return Card(
      color: noQuestions ? Wf.fill : Wf.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => GameControlScreen.open(context, game.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(
                game: game,
                subtitle: subtitle,
                badge: noQuestions
                    ? const WfBadge('No questions', onGrey: true)
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: switch (game.status) {
                  GameStatus.upcoming => _UpcomingBody(game: game),
                  GameStatus.live => _LiveBody(game: game),
                  GameStatus.finished when noQuestions => _NoQuestionsBody(
                    game: game,
                  ),
                  GameStatus.finished => _FinishedBody(game: game),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.game, required this.subtitle, this.badge});

  final Game game;
  final String subtitle;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final live = game.status == GameStatus.live;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                game.title,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: text.bodyMedium?.copyWith(color: Wf.muted)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: EdgeInsets.only(top: 2, right: live ? 8 : 0),
          child: badge ?? GameStatusBadge(game: game),
        ),
        if (!live)
          SizedBox(
            width: 36,
            height: 32,
            child: IconButton(
              tooltip: 'Manage game',
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.more_vert),
              onPressed: () => showManageGameSheet(context, game),
            ),
          ),
      ],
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

class _UpcomingBody extends StatelessWidget {
  const _UpcomingBody({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        WfProgress(value: game.registeredTeamIds.length, max: game.teamLimit),
        if (!game.isFull) ...[
          const SizedBox(height: 16),
          WfButtonRow(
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

class _LiveBody extends ConsumerWidget {
  const _LiveBody({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider(game.id));
    final leader = board.isEmpty || board.first.total == 0
        ? '—'
        : board.first.teamName;

    return Column(
      children: [
        const SizedBox(height: 20),
        Row(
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
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: WfButton(
            'Open scoring',
            primary: true,
            onPressed: () => GameControlScreen.open(
              context,
              game.id,
              tab: GameControlTab.scoring,
            ),
          ),
        ),
        const SizedBox(height: 12),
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
            WfButton(
              'End game',
              onPressed: () => showEndGameDialog(context, game, board),
            ),
          ],
        ),
      ],
    );
  }
}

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
          style: text.labelLarge?.copyWith(
            color: Wf.muted,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: small
              ? text.titleMedium?.copyWith(fontWeight: FontWeight.w700)
              : text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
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
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Text('Winner', style: text.bodyMedium?.copyWith(color: Wf.muted)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                winners.isEmpty ? 'No scores' : winners.join(', '),
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        WfButtonRow(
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
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Center(
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: Wf.ink),
          onPressed: () => GameControlScreen.open(
            context,
            game.id,
            tab: GameControlTab.questions,
          ),
          child: Text(
            'Add questions to Past Questions',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
