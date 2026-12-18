import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import 'control_widgets.dart';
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

    final checks = [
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
        onAction: () => widget.onShowTab(GameControlTab.questions),
      ),
      if (missing.isNotEmpty)
        _CheckRow(
          done: false,
          title: missing.length == 1
              ? '1 question has no answer'
              : '${missing.length} questions have no answer',
          subtitle: 'Round ${missing.first.round}',
          action: 'Fix',
          onAction: () => widget.onShowTab(GameControlTab.questions),
        ),
    ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Wf.s4, 0, Wf.s4, Wf.s4),
            children: [
              const WfSectionLabel('Pre-start checklist'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Wf.s1),
                  child: Column(
                    children: [
                      for (final (i, row) in checks.indexed) ...[
                        if (i > 0) const Divider(indent: 60, endIndent: Wf.s4),
                        row,
                      ],
                    ],
                  ),
                ),
              ),
              const WfSectionLabel('Starting round'),
              RoundPicker(
                count: game.roundCount,
                selected: _startRound + 1,
                onSelected: (r) => setState(() => _startRound = r - 1),
              ),
              const SizedBox(height: Wf.s4),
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Once live, this tab rebuilds as the scoring view.
              WfButton(
                'Start game',
                primary: true,
                onPressed: () =>
                    startGame(context, game, round: _startRound + 1),
              ),
              const SizedBox(height: Wf.s1),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Wf.muted,
                  minimumSize: const Size.fromHeight(44),
                ),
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
      padding: const EdgeInsets.fromLTRB(Wf.s4, Wf.s3, Wf.s1, Wf.s3),
      child: Row(
        children: [
          // A ticked or empty box, read like a checklist on paper.
          AnimatedContainer(
            duration: Wf.motion(context, Wf.smooth),
            curve: Wf.curve,
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: done ? Wf.turquoise : Wf.card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: done ? Wf.turquoise : Wf.line,
                width: 2,
              ),
            ),
            child: done
                ? const Icon(Icons.check_rounded, size: 18, color: Wf.card)
                : null,
          ),
          const SizedBox(width: Wf.s4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(color: Wf.muted),
                ),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onAction,
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

/// One score change made on this phone, for the line above Undo.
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
    final muted = text.bodyMedium?.copyWith(color: Wf.muted);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Wf.s4),
            children: [
              RoundPicker(
                count: _game.roundCount,
                selected: _round,
                // can fix earlier rounds, but not score one that hasn't
                // started; tapping a later round offers to start it
                enabledCount: _live ? _currentRound : null,
                onSelected: (r) => setState(() => _round = r),
                onLockedSelected: (r) => switchRound(context, _game, r),
              ),
              if (_live) ...[
                const SizedBox(height: Wf.s3),
                Row(
                  children: [
                    Text(
                      'Step',
                      style: text.titleSmall?.copyWith(
                        color: Wf.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: Wf.s3),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Wf.fill,
                        borderRadius: BorderRadius.circular(Wf.radius),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final step in _steps)
                            _StepChip(
                              key: ValueKey('step-$step'),
                              step: step,
                              selected: _step == step,
                              onTap: () => setState(() => _step = step),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Wf.s2),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: AnimatedSwitcher(
                          duration: Wf.motion(context, Wf.fast),
                          child: _pending > 0
                              ? Text(
                                  'Saving…',
                                  key: const ValueKey('saving'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: muted,
                                )
                              : Row(
                                  key: const ValueKey('saved'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: Wf.turquoise,
                                    ),
                                    const SizedBox(width: Wf.s1),
                                    Flexible(
                                      child: Text(
                                        'Saved',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: muted,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: Wf.s4),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Wf.s1),
                  child: Column(
                    children: [
                      for (final (i, id) in teamIds.indexed) ...[
                        if (i > 0)
                          const Divider(indent: Wf.s3, endIndent: Wf.s3),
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
                    ],
                  ),
                ),
              ),
              if (_live)
                Padding(
                  padding: const EdgeInsets.only(top: Wf.s3),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // What Undo would take back, or where the game is.
                AnimatedSwitcher(
                  duration: Wf.motion(context, Wf.fast),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: last == null
                      ? Text(
                          'Round $_currentRound of ${_game.roundCount}',
                          key: const ValueKey('round'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted,
                        )
                      : Row(
                          key: ValueKey(_changes.length),
                          children: [
                            const Icon(
                              Icons.history_rounded,
                              size: 18,
                              color: Wf.muted,
                            ),
                            const SizedBox(width: Wf.s2),
                            Flexible(
                              child: Text(
                                '${names[last.teamId]?.name ?? ''} '
                                '${last.delta > 0 ? '+' : ''}${last.delta}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: Wf.s2),
                            Flexible(
                              child: Text(
                                'Round ${last.round} · ${_time.format(last.at)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(
                                  color: Wf.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: Wf.s3),
                WfButtonRow(
                  children: [
                    WfButton('Undo', onPressed: canUndo ? _undo : null),
                    _lastRound
                        ? WfPressable(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Wf.danger,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Wf.s3,
                                ),
                              ),
                              onPressed: () =>
                                  showEndGameDialog(context, _game),
                              child: const Text(
                                'End game',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                        : WfButton(
                            'Next round',
                            primary: true,
                            onPressed: () =>
                                switchRound(context, _game, _currentRound + 1),
                          ),
                  ],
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
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      scrollable: true,
      title: Text('${widget.teamName} · Round ${widget.round}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          textAlign: TextAlign.center,
          style: text.headlineMedium,
          decoration: const InputDecoration(
            labelText: 'Score',
            errorMaxLines: 2,
            fillColor: Wf.page,
          ),
          validator: _validate,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: dialogActions(
        confirm: 'Save',
        onCancel: () => Navigator.pop(context),
        onConfirm: _submit,
      ),
    );
  }
}

/// One cell of the step picker; the selected one gets the blue thumb.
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
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!selected) Wf.tick();
          onTap();
        },
        child: SizedBox(
          width: 48,
          height: 48,
          child: Padding(
            padding: const EdgeInsets.all(Wf.s1),
            child: AnimatedContainer(
              duration: Wf.motion(context, Wf.smooth),
              curve: Wf.curve,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? Wf.lapis : Wf.fill,
                borderRadius: BorderRadius.circular(12),
              ),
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
    // The name's nearest Row is this one, with the buttons in it.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Wf.s3, vertical: Wf.s2),
      child: Row(
        children: [
          RankTile(rank, size: 28),
          const SizedBox(width: Wf.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (editable)
                  TickingText(
                    'Total $total',
                    alignment: AlignmentDirectional.centerStart,
                    style: text.bodySmall?.copyWith(color: Wf.muted),
                  ),
              ],
            ),
          ),
          if (editable) ...[
            const SizedBox(width: Wf.s2),
            _SquareButton(
              tooltip: 'Minus',
              icon: Icons.remove_rounded,
              dark: false,
              onTap: onMinus,
            ),
            const SizedBox(width: Wf.s1),
            Tooltip(
              message: 'Type a score',
              child: Material(
                color: Wf.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Wf.radiusSm),
                  side: const BorderSide(color: Wf.line, width: 1.5),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(Wf.radiusSm),
                  onTap: onTapScore,
                  child: SizedBox(
                    width: 52,
                    height: 48,
                    child: Center(
                      child: TickingText(
                        '$score',
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Wf.s1),
            _SquareButton(
              tooltip: 'Plus',
              icon: Icons.add_rounded,
              dark: true,
              onTap: onPlus,
            ),
          ] else ...[
            const SizedBox(width: Wf.s3),
            Text(
              '$total',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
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
      child: WfPressable(
        child: Material(
          color: dark ? Wf.ink : Wf.fill,
          borderRadius: BorderRadius.circular(Wf.radiusSm),
          child: InkWell(
            borderRadius: BorderRadius.circular(Wf.radiusSm),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icon, color: dark ? Colors.white : Wf.ink),
            ),
          ),
        ),
      ),
    );
  }
}
