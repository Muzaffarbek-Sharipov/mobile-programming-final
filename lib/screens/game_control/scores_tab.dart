import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import 'end_game_dialog.dart';
import 'game_actions.dart';
import 'game_control_screen.dart';

/// Scoring tab of Game Control.
///
/// Upcoming game: pre-start checklist and Start game (wireframe C5 "Ready to
/// start"). Live game: round selector, step, − score + per team, Undo and
/// Next round / End game (wireframe C5 "Scoring"). Finished: final totals.
///
/// Scores come from the game: + / − and typed scores go through
/// `gamesProvider.updateScore`, Undo through `gamesProvider.undo`, so the
/// students' leaderboard updates right away.
class ScoresTab extends StatelessWidget {
  const ScoresTab({super.key, required this.game, required this.onShowTab});

  final Game game;
  final ValueChanged<GameControlTab> onShowTab;

  @override
  Widget build(BuildContext context) => switch (game.status) {
    GameStatus.upcoming => _ReadyToStart(game: game, onShowTab: onShowTab),
    _ => _Scoring(game: game),
  };
}

class _ReadyToStart extends ConsumerStatefulWidget {
  const _ReadyToStart({required this.game, required this.onShowTab});

  final Game game;
  final ValueChanged<GameControlTab> onShowTab;

  @override
  ConsumerState<_ReadyToStart> createState() => _ReadyToStartState();
}

class _ReadyToStartState extends ConsumerState<_ReadyToStart> {
  int _startRound = 0;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final questions = watchQuestionsFor(ref, game.id);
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
                        done: game.registeredTeamIds.isNotEmpty,
                        title:
                            '${plural(game.registeredTeamIds.length, 'team')} '
                            'registered',
                        subtitle: 'Registration closes on start',
                        action: 'View',
                        onAction: () => widget.onShowTab(GameControlTab.teams),
                      ),
                      _CheckRow(
                        done: questions.isNotEmpty,
                        title: questions.isEmpty
                            ? 'No questions yet'
                            : '${plural(questions.length, 'question')} in '
                                  '${plural(rounds, 'round')}',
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
                // Once live, this tab rebuilds as the scoring view.
                child: WfButton(
                  'Start game',
                  primary: true,
                  onPressed: () =>
                      startGame(context, game, round: _startRound + 1),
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

/// One score change made on this phone, for the line next to Undo.
typedef _Change = ({String teamId, int round, int delta, DateTime at});

class _Scoring extends ConsumerStatefulWidget {
  const _Scoring({required this.game});

  final Game game;

  @override
  ConsumerState<_Scoring> createState() => _ScoringState();
}

class _ScoringState extends ConsumerState<_Scoring>
    with AutomaticKeepAliveClientMixin {
  static const _steps = [1, 5, 10];
  static final _time = DateFormat('HH:mm');

  late int _round = _currentRound;
  int _step = 1;

  /// Changes made here, newest last. Undo in the provider is per game, so
  /// this only labels them; the score itself always comes from the game.
  final _changes = <_Change>[];

  /// Writes still on their way, for "Saving…" / "Saved".
  int _pending = 0;

  // Keeps the step and the selected round when switching tabs.
  @override
  bool get wantKeepAlive => true;

  Game get _game => widget.game;
  bool get _live => _game.status == GameStatus.live;
  int get _currentRound => _game.currentRound.clamp(1, _game.roundCount);
  bool get _lastRound => _currentRound >= _game.roundCount;
  GamesNotifier get _notifier => ref.read(gamesProvider.notifier);

  int _score(String teamId, int round) {
    final rounds = _game.scores[teamId] ?? const <int>[];
    return round <= rounds.length ? rounds[round - 1] : 0;
  }

  @override
  void didUpdateWidget(_Scoring old) {
    super.didUpdateWidget(old);
    // The round moved on (here or on another phone): follow it.
    if (old.game.currentRound != _game.currentRound) _round = _currentRound;
  }

  Future<void> _save(
    String teamId,
    Future<void> Function() write, {
    required int delta,
  }) async {
    setState(() => _pending++);
    try {
      await write();
      if (delta != 0) {
        _changes.add((
          teamId: teamId,
          round: _round,
          delta: delta,
          at: DateTime.now(),
        ));
      }
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _pending--);
    }
  }

  void _add(String teamId, int delta) {
    final before = _score(teamId, _round);
    final after = (before + delta) < 0 ? 0 : before + delta;
    if (after == before) return;
    _save(
      teamId,
      () => _notifier.updateScore(_game.id, teamId, _round, delta: delta),
      delta: after - before,
    );
  }

  Future<void> _type(String teamId, String teamName) async {
    final before = _score(teamId, _round);
    final value = await _askScore(context, teamName, _round, before);
    if (value == null || value == before) return;
    await _save(
      teamId,
      () => _notifier.updateScore(_game.id, teamId, _round, value: value),
      delta: value - before,
    );
  }

  Future<void> _undo() async {
    setState(() => _pending++);
    try {
      await _notifier.undo(_game.id);
      if (_changes.isNotEmpty) _changes.removeLast();
    } catch (e) {
      if (mounted) showActionError(context, e);
    } finally {
      if (mounted) setState(() => _pending--);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final text = Theme.of(context).textTheme;
    final names = watchTeamsById(ref);
    final board = ref.watch(leaderboardProvider(_game.id));
    final rank = {for (final e in board) e.teamId: e.rank};
    // Rows stay in registration order while scoring. If they re-sorted by
    // total, a team overtaking another would move under the coordinator's
    // finger and the next tap would score the wrong team.
    final teamIds = _live
        ? _game.registeredTeamIds
        : [for (final e in board) e.teamId];
    final canUndo = _live && _notifier.canUndo(_game.id);
    final last = _changes.isEmpty ? null : _changes.last;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              WfSegmented(
                labels: [
                  for (var r = 1; r <= _game.roundCount; r++) 'Round $r',
                ],
                selected: _round - 1,
                // can fix earlier rounds, but not score one that hasn't
                // started; tapping a later round offers to start it
                enabledCount: _live ? _currentRound : null,
                onSelected: (i) => setState(() => _round = i + 1),
                onLockedSelected: (i) => switchRound(context, _game, i + 1),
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
                          key: ValueKey('step-$step'),
                          step: step,
                          selected: _step == step,
                          onTap: () => setState(() => _step = step),
                        ),
                      ),
                    const Spacer(),
                    if (_pending > 0)
                      Text(
                        'Saving…',
                        style: text.bodyMedium?.copyWith(color: Wf.muted),
                      )
                    else ...[
                      const Icon(Icons.check, size: 18, color: Wf.muted),
                      const SizedBox(width: 4),
                      Text(
                        'Saved',
                        style: text.bodyMedium?.copyWith(color: Wf.muted),
                      ),
                    ],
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
                          key: ValueKey(id),
                          rank: rank[id] ?? 0,
                          name: names[id]?.name ?? 'Unknown team',
                          score: _score(id, _round),
                          total: _game.totalFor(id),
                          editable: _live,
                          onMinus: () => _add(id, -_step),
                          onPlus: () => _add(id, _step),
                          onTapScore: () =>
                              _type(id, names[id]?.name ?? 'this team'),
                        ),
                    ],
                  ),
                ),
              ),
              if (_live)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Tap a score to type it.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(color: Wf.muted),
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
                  onPressed: canUndo ? _undo : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: last == null
                      ? Text(
                          'Round $_currentRound of ${_game.roundCount}',
                          style: text.bodyMedium?.copyWith(color: Wf.muted),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${names[last.teamId]?.name ?? ''} '
                              '${last.delta > 0 ? '+' : ''}${last.delta}',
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
                        onPressed: () => showEndGameDialog(context, _game),
                      )
                    : WfButton(
                        'Next round',
                        primary: true,
                        onPressed: () =>
                            switchRound(context, _game, _currentRound + 1),
                      ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Asks for a score as a whole number ≥ 0. Returns null on Cancel.
Future<int?> _askScore(
  BuildContext context,
  String teamName,
  int round,
  int current,
) {
  return showDialog<int>(
    context: context,
    builder: (_) => WfTheme(
      child: _ScoreDialog(teamName: teamName, round: round, current: current),
    ),
  );
}

class _ScoreDialog extends StatefulWidget {
  const _ScoreDialog({
    required this.teamName,
    required this.round,
    required this.current,
  });

  final String teamName;
  final int round;
  final int current;

  @override
  State<_ScoreDialog> createState() => _ScoreDialogState();
}

class _ScoreDialogState extends State<_ScoreDialog> {
  // Owned by the dialog, so it lives until the closing animation is done.
  late final _controller = TextEditingController(text: '${widget.current}');
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static String? _validate(String? value) {
    final n = int.tryParse(value?.trim() ?? '');
    if (n == null || n < 0) return 'Whole number, 0 or more';
    if (n > 999) return 'That score is too high';
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, int.parse(_controller.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.teamName} · Round ${widget.round}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Score',
            errorMaxLines: 2,
            filled: true,
            fillColor: Wf.page,
          ),
          validator: _validate,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        WfButtonRow(
          children: [
            WfButton('Cancel', onPressed: () => Navigator.pop(context)),
            WfButton('Save', primary: true, onPressed: _submit),
          ],
        ),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    super.key,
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
    super.key,
    required this.rank,
    required this.name,
    required this.score,
    required this.total,
    required this.editable,
    required this.onMinus,
    required this.onPlus,
    required this.onTapScore,
  });

  final int rank;
  final String name;
  final int score;
  final int total;
  final bool editable;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onTapScore;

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
            Tooltip(
              message: 'Type a score',
              child: Material(
                color: Wf.fillLight,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onTapScore,
                  child: SizedBox(
                    width: 52,
                    height: 44,
                    child: Center(
                      child: Text(
                        '$score',
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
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
