import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard/sample_games.dart';
import '../dashboard/wireframe_style.dart';
import 'end_game_dialog.dart';
import 'game_control_screen.dart';

/// Scoring tab of Game Control.
///
/// Upcoming game: pre-start checklist and Start game (wireframe C5 "Ready to
/// start"). Live game: round selector, step, − score + per team, Undo and
/// Next round / End game (wireframe C5 "Scoring"). Finished: final totals.
///
/// Scores are kept in local state for now. On Dec 18–19 they move to
/// `gamesProvider.updateScore` / `undo` so every phone sees the change.
class ScoresTab extends StatelessWidget {
  const ScoresTab({
    super.key,
    required this.game,
    required this.onShowTab,
    required this.onScoresChanged,
  });

  final SampleGame game;
  final ValueChanged<GameControlTab> onShowTab;
  final ValueChanged<Map<String, List<int>>> onScoresChanged;

  @override
  Widget build(BuildContext context) => switch (game.status) {
    SampleStatus.upcoming => _ReadyToStart(game: game, onShowTab: onShowTab),
    _ => _Scoring(game: game, onScoresChanged: onScoresChanged),
  };
}

class _ReadyToStart extends StatefulWidget {
  const _ReadyToStart({required this.game, required this.onShowTab});

  final SampleGame game;
  final ValueChanged<GameControlTab> onShowTab;

  @override
  State<_ReadyToStart> createState() => _ReadyToStartState();
}

class _ReadyToStartState extends State<_ReadyToStart> {
  int _startRound = 0;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final questions = sampleQuestionsFor(game.id);
    final missing = [
      for (final q in questions)
        if (q.answer.isEmpty) q,
    ];
    final rounds = {for (final q in questions) q.round}.length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              const WfSectionLabel('Pre-start checklist'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      _CheckRow(
                        done: game.registeredCount > 0,
                        title: '${game.registeredCount} teams registered',
                        subtitle: 'Registration closes on start',
                        action: 'View',
                        onAction: () => widget.onShowTab(GameControlTab.teams),
                      ),
                      _CheckRow(
                        done: questions.isNotEmpty,
                        title:
                            '${questions.length} questions in $rounds '
                            '${rounds == 1 ? 'round' : 'rounds'}',
                        subtitle: 'Can also be added later',
                        action: 'View',
                        onAction: () =>
                            widget.onShowTab(GameControlTab.questions),
                      ),
                      if (missing.isNotEmpty)
                        _CheckRow(
                          done: false,
                          title: missing.length == 1
                              ? '1 question has no answer'
                              : '${missing.length} questions have no answer',
                          subtitle: 'Round ${missing.first.round}',
                          action: 'Fix',
                          onAction: () =>
                              widget.onShowTab(GameControlTab.questions),
                        ),
                    ],
                  ),
                ),
              ),
              const WfSectionLabel('Starting round'),
              WfSegmented(
                labels: [for (var r = 1; r <= game.roundCount; r++) 'Round $r'],
                selected: _startRound,
                onSelected: (i) => setState(() => _startRound = i),
              ),
              const SizedBox(height: 16),
              const WfNote(
                'Once started, the game shows as Live to every student '
                'and the leaderboard opens.',
              ),
            ],
          ),
        ),
        WfBottomBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                // TODO(aslbek): confirm + gamesProvider.startGame (Dec 21).
                child: WfButton(
                  'Start game',
                  primary: true,
                  onPressed: () => showComingSoon(context, 'Starting the game'),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Wf.ink),
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Not yet'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.done,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onAction,
  });

  final bool done;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: done ? Wf.ink : Wf.fill,
              borderRadius: BorderRadius.circular(6),
            ),
            child: done
                ? const Icon(Icons.check, size: 18, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(color: Wf.muted),
                ),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Wf.ink),
            onPressed: onAction,
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

class _Change {
  _Change(this.teamId, this.round, this.before, this.after)
    : at = DateTime.now();

  final String teamId;
  final int round;
  final int before;
  final int after;
  final DateTime at;
}

class _Scoring extends StatefulWidget {
  const _Scoring({required this.game, required this.onScoresChanged});

  final SampleGame game;
  final ValueChanged<Map<String, List<int>>> onScoresChanged;

  @override
  State<_Scoring> createState() => _ScoringState();
}

class _ScoringState extends State<_Scoring> with AutomaticKeepAliveClientMixin {
  static const _steps = [1, 5, 10];
  static final _time = DateFormat('HH:mm');

  late final Map<String, List<int>> _scores = {
    for (final id in widget.game.registeredTeamIds)
      id: List.generate(widget.game.roundCount, (r) {
        final rounds = widget.game.scores[id] ?? const <int>[];
        return r < rounds.length ? rounds[r] : 0;
      }),
  };
  late int _liveRound = widget.game.currentRound.clamp(
    1,
    widget.game.roundCount,
  );
  late int _round = _liveRound;
  int _step = 1;
  final _history = <_Change>[];

  // TabBarView drops tabs that are off screen. Without this every score
  // change and the undo history were lost when switching to Teams and back.
  @override
  bool get wantKeepAlive => true;

  bool get _live => widget.game.status == SampleStatus.live;
  bool get _lastRound => _liveRound >= widget.game.roundCount;

  int _total(String id) => _scores[id]!.fold(0, (a, b) => a + b);

  // Same total = same place, like 1, 2, 2, 4.
  int _rank(String id) {
    final mine = _total(id);
    return 1 + _scores.keys.where((other) => _total(other) > mine).length;
  }

  // The parent gets a copy, not the map we keep changing.
  void _report() => widget.onScoresChanged({
    for (final MapEntry(:key, :value) in _scores.entries) key: [...value],
  });

  void _change(String teamId, int delta) {
    final before = _scores[teamId]![_round - 1];
    final after = (before + delta).clamp(0, 999);
    if (after == before) return;
    setState(() {
      _scores[teamId]![_round - 1] = after;
      _history.add(_Change(teamId, _round, before, after));
    });
    _report();
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      final last = _history.removeLast();
      _scores[last.teamId]![last.round - 1] = last.before;
    });
    _report();
  }

  void _nextRound() {
    // TODO(aslbek): gamesProvider.setRound (Dec 22).
    setState(() => _round = ++_liveRound);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final text = Theme.of(context).textTheme;
    final game = widget.game;
    // Rows stay in registration order while scoring. If they re-sorted by
    // total, a team overtaking another would move under the coordinator's
    // finger and the next tap would score the wrong team.
    final teamIds = _live
        ? game.registeredTeamIds
        : ([...game.registeredTeamIds]
            ..sort((a, b) => _total(b).compareTo(_total(a))));
    final last = _history.isEmpty ? null : _history.last;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              WfSegmented(
                labels: [for (var r = 1; r <= game.roundCount; r++) 'Round $r'],
                selected: _round - 1,
                // can fix earlier rounds, but not score one that hasn't started
                enabledCount: _live ? _liveRound : null,
                onSelected: (i) => setState(() => _round = i + 1),
              ),
              if (_live) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Step',
                      style: text.titleSmall?.copyWith(
                        color: Wf.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    for (final step in _steps)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _StepChip(
                          step: step,
                          selected: _step == step,
                          onTap: () => setState(() => _step = step),
                        ),
                      ),
                    const Spacer(),
                    const Icon(Icons.check, size: 18, color: Wf.muted),
                    const SizedBox(width: 4),
                    Text(
                      'Saved',
                      style: text.bodyMedium?.copyWith(color: Wf.muted),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      for (final id in teamIds)
                        _ScoreRow(
                          rank: _rank(id),
                          name: sampleTeamById(id)?.name ?? id,
                          score: _scores[id]![_round - 1],
                          total: _total(id),
                          editable: _live,
                          onMinus: () => _change(id, -_step),
                          onPlus: () => _change(id, _step),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_live)
          WfBottomBar(
            child: Row(
              children: [
                WfButton(
                  'Undo',
                  icon: Icons.undo,
                  onPressed: _history.isEmpty ? null : _undo,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: last == null
                      ? Text(
                          'Round $_liveRound of ${game.roundCount}',
                          style: text.bodyMedium?.copyWith(color: Wf.muted),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${sampleTeamById(last.teamId)?.name ?? ''} '
                              '${last.after > last.before ? '+' : ''}'
                              '${last.after - last.before}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Round ${last.round} · ${_time.format(last.at)}',
                              style: text.bodySmall?.copyWith(color: Wf.muted),
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 12),
                _lastRound
                    ? WfButton(
                        'End game',
                        primary: true,
                        onPressed: () =>
                            showEndGameDialog(context, game, _scores),
                      )
                    : WfButton(
                        'Next round',
                        primary: true,
                        onPressed: _nextRound,
                      ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    required this.step,
    required this.selected,
    required this.onTap,
  });

  final int step;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Wf.ink : Wf.fill,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 52,
          height: 44,
          child: Center(
            child: Text(
              '$step',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : Wf.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.rank,
    required this.name,
    required this.score,
    required this.total,
    required this.editable,
    required this.onMinus,
    required this.onPlus,
  });

  final int rank;
  final String name;
  final int score;
  final int total;
  final bool editable;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (editable)
                  Text(
                    'Total $total',
                    style: text.bodySmall?.copyWith(color: Wf.muted),
                  ),
              ],
            ),
          ),
          if (editable) ...[
            _SquareButton(
              tooltip: 'Minus',
              icon: Icons.remove,
              dark: false,
              onTap: onMinus,
            ),
            const SizedBox(width: 6),
            Container(
              width: 52,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Wf.fillLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$score',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 6),
            _SquareButton(
              tooltip: 'Plus',
              icon: Icons.add,
              dark: true,
              onTap: onPlus,
            ),
          ] else
            Text(
              '$total',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.tooltip,
    required this.icon,
    required this.dark,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: dark ? Wf.ink : Wf.fill,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: dark ? Colors.white : Wf.ink),
          ),
        ),
      ),
    );
  }
}
