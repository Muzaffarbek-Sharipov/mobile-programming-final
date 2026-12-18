import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/state_views.dart';
import '../dashboard/wireframe_style.dart';

/// Past Questions (route `/past-questions`): questions and answers of
/// finished games, for practice.
///
/// Questions are grouped by game (newest first), then by round. Each
/// question is a card built on an [ExpansionTile]: the question is always
/// visible, the answer slides open after a tap.
///
/// The questions come from `questionsProvider` and the game titles and
/// dates from `gamesProvider`. Only finished games are shown. Above the
/// list: search, a game dropdown and a date range; they combine, see
/// [filterPastQuestions].
class PastQuestionsScreen extends ConsumerStatefulWidget {
  const PastQuestionsScreen({super.key, this.gameId});

  /// Pre-filter from the Game Page: the game picked in the dropdown when
  /// the screen opens. Ignored if that game has no past questions.
  final String? gameId;

  @override
  ConsumerState<PastQuestionsScreen> createState() =>
      _PastQuestionsScreenState();
}

class _PastQuestionsScreenState extends ConsumerState<PastQuestionsScreen> {
  final _search = TextEditingController();
  String _query = '';
  late String? _gameId = widget.gameId;
  DateTimeRange? _dates;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _dates,
      helpText: 'Games played between',
    );
    if (picked != null) setState(() => _dates = picked);
  }

  void _clearFilters() {
    _search.clear();
    setState(() {
      _query = '';
      _gameId = null;
      _dates = null;
    });
  }

  void _retry() {
    ref.invalidate(gamesProvider);
    ref.invalidate(questionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final questions = ref.watch(questionsProvider);
    final games = ref.watch(gamesProvider);

    final Widget body;
    if (questions.hasError || games.hasError) {
      body = ErrorView(
        message: 'Could not load past questions',
        onRetry: _retry,
      );
    } else if (questions.value case final qs? when games.value != null) {
      body = _buildList(qs, games.value!);
    } else {
      body = const LoadingView();
    }

    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('Past Questions')),
        body: body,
      ),
    );
  }

  Widget _buildList(List<Question> questions, List<Game> games) {
    final all = filterPastQuestions(questions, games);
    if (all.isEmpty) {
      return const EmptyState(
        icon: Icons.quiz_rounded,
        art: WfArtwork.questions,
        message:
            'No past questions yet.\n'
            'They show up here after a game ends.',
      );
    }

    // Games in the dropdown: finished games that have questions, newest
    // first (the order of [all]).
    final titles = <String, String>{
      for (final q in all) q.gameId: _titleOf(games, q.gameId),
    };
    // A gameId from the Game Page that has no past questions (or is not
    // loaded) picks nothing.
    final gameId = titles.containsKey(_gameId) ? _gameId : null;
    final hasFilters = _query.isNotEmpty || gameId != null || _dates != null;

    final shown = filterPastQuestions(
      all,
      games,
      query: _query,
      gameId: gameId,
      dates: _dates,
    );
    final groups = groupByGameAndRound(shown);

    return ListView(
      padding: const EdgeInsets.fromLTRB(Wf.s4, Wf.s2, Wf.s4, Wf.s6),
      children: [
        _SearchField(
          controller: _search,
          onChanged: (value) => setState(() => _query = value.trim()),
        ),
        const SizedBox(height: Wf.s3),
        Wrap(
          spacing: Wf.s2,
          runSpacing: Wf.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _GameFilter(
              value: gameId,
              titles: titles,
              onChanged: (id) => setState(() => _gameId = id),
            ),
            _DateFilter(range: _dates, onTap: _pickDates),
            if (hasFilters) _ClearFiltersButton(onPressed: _clearFilters),
          ],
        ),
        const SizedBox(height: Wf.s2),
        if (groups.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: Wf.s6),
            child: EmptyState(
              icon: Icons.search_rounded,
              art: WfArtwork.search,
              message: 'No questions match these filters',
            ),
          ),
        for (final game in groups) ...[
          WfSectionLabel(titles[game.gameId] ?? 'Game'),
          for (final round in game.rounds) ...[
            _RoundLabel(round.round),
            for (final question in round.questions)
              Padding(
                padding: const EdgeInsets.only(bottom: Wf.s3),
                child: _QuestionCard(
                  key: ValueKey(question.id),
                  question: question,
                ),
              ),
          ],
        ],
      ],
    );
  }

  static String _titleOf(List<Game> games, String gameId) {
    for (final g in games) {
      if (g.id == gameId) return g.title;
    }
    return 'Game';
  }
}

/// Past questions that match every filter that is set, newest game first.
///
/// Only questions of finished games are kept. Then, each only when set:
/// - [query]: the question or its answer contains it (case ignored),
/// - [gameId]: the question is from that game,
/// - [dates]: the game was played on a day inside the range (both ends
///   included).
///
/// Inside a game the questions keep their order.
List<Question> filterPastQuestions(
  List<Question> questions,
  List<Game> games, {
  String query = '',
  String? gameId,
  DateTimeRange? dates,
}) {
  final finished = {
    for (final g in games)
      if (g.status == GameStatus.finished) g.id: g,
  };
  final needle = query.trim().toLowerCase();
  final from = dates == null ? null : DateUtils.dateOnly(dates.start);
  final to = dates == null ? null : DateUtils.dateOnly(dates.end);

  bool matches(Question q) {
    final game = finished[q.gameId];
    if (game == null) return false;
    if (gameId != null && q.gameId != gameId) return false;
    if (from != null && to != null) {
      final day = DateUtils.dateOnly(game.startTime);
      if (day.isBefore(from) || day.isAfter(to)) return false;
    }
    if (needle.isNotEmpty &&
        !q.text.toLowerCase().contains(needle) &&
        !q.answer.toLowerCase().contains(needle)) {
      return false;
    }
    return true;
  }

  final kept = questions.indexed.where((e) => matches(e.$2)).toList()
    // Newest game first; the index keeps the sort stable.
    ..sort((a, b) {
      final byDate = finished[b.$2.gameId]!.startTime.compareTo(
        finished[a.$2.gameId]!.startTime,
      );
      return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
    });
  return [for (final (_, q) in kept) q];
}

/// White "Search questions" field with a search icon.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: const InputDecoration(
        hintText: 'Search questions',
        prefixIcon: Icon(Icons.search_rounded, color: Wf.muted),
      ),
    );
  }
}

/// "Clear filters" text button, shown while any filter is set.
class _ClearFiltersButton extends StatelessWidget {
  const _ClearFiltersButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 48),
        textStyle: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      child: const Text('Clear filters'),
    );
  }
}

/// Pill around a filter control: light blue when the filter is set, white
/// with a thin border when it is not. The colour fades between the two.
class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fg = active ? Wf.lapis : Wf.ink;
    return AnimatedContainer(
      duration: Wf.motion(context, Wf.smooth),
      curve: Wf.curve,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: Wf.s4),
      decoration: BoxDecoration(
        color: active ? Wf.lapisSoft : Wf.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: active ? Wf.lapisSoft : Wf.line),
      ),
      child: DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700, color: fg),
        child: IconTheme.merge(
          data: IconThemeData(color: fg, size: 20),
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
  }
}

/// "Game · All" pill with a [DropdownButton] of the games. Once a game is
/// picked the pill shows its title.
class _GameFilter extends StatelessWidget {
  const _GameFilter({
    required this.value,
    required this.titles,
    required this.onChanged,
  });

  /// Selected game id, null for all games.
  final String? value;
  final Map<String, String> titles;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = value != null;
    final fg = active ? Wf.lapis : Wf.ink;
    final text = Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontWeight: FontWeight.w700);
    Widget pillLabel(String label) => Center(
      child: ConstrainedBox(
        // The button is as wide as its longest title, so keep that short.
        constraints: const BoxConstraints(maxWidth: 170),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text?.copyWith(color: fg),
        ),
      ),
    );
    return _FilterPill(
      active: active,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          key: const ValueKey('game-filter'),
          value: value,
          onChanged: onChanged,
          isDense: true,
          icon: const Icon(Icons.expand_more_rounded, size: 20),
          borderRadius: BorderRadius.circular(Wf.radius),
          dropdownColor: Wf.card,
          iconEnabledColor: fg,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Wf.ink),
          // What the closed pill shows: "Game · All", or the picked game's
          // title. With no game picked the button shows its hint.
          hint: pillLabel('Game · All'),
          selectedItemBuilder: (context) => [
            for (final label in ['Game · All', ...titles.values])
              pillLabel(label),
          ],
          items: [
            const DropdownMenuItem(value: null, child: Text('All games')),
            for (final MapEntry(key: id, value: title) in titles.entries)
              DropdownMenuItem(value: id, child: Text(title)),
          ],
        ),
      ),
    );
  }
}

/// "Date" pill that opens [showDateRangePicker]. Shows the picked range,
/// e.g. "1 Dec – 14 Dec".
class _DateFilter extends StatelessWidget {
  const _DateFilter({required this.range, required this.onTap});

  final DateTimeRange? range;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final range = this.range;
    final format = DateFormat('d MMM');
    final label = range == null
        ? 'Date'
        : '${format.format(range.start)} – ${format.format(range.end)}';
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: _FilterPill(
          active: range != null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.date_range_rounded),
              const SizedBox(width: Wf.s2),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}

/// Questions of one game, split by round.
typedef GameQuestions = ({String gameId, List<RoundQuestions> rounds});

/// Questions of one round.
typedef RoundQuestions = ({int round, List<Question> questions});

/// Groups [questions] by game (in the order the games first appear), then
/// by round (ascending). Questions keep their order inside a round.
List<GameQuestions> groupByGameAndRound(List<Question> questions) {
  final byGame = <String, Map<int, List<Question>>>{};
  for (final q in questions) {
    byGame
        .putIfAbsent(q.gameId, () => {})
        .putIfAbsent(q.round, () => [])
        .add(q);
  }
  return [
    for (final MapEntry(key: gameId, value: byRound) in byGame.entries)
      (
        gameId: gameId,
        rounds: [
          for (final round in byRound.keys.toList()..sort())
            (round: round, questions: byRound[round]!),
        ],
      ),
  ];
}

/// "ROUND 1" label above the questions of a round.
class _RoundLabel extends StatelessWidget {
  const _RoundLabel(this.round);

  final int round;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Wf.s2),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: WfBadge('Round $round'),
      ),
    );
  }
}

/// White card with the question. Closed, it shows a "Tap to reveal answer"
/// bar; a tap on the card slides the answer open, with "Hide answer" under
/// it. The answer is only built while open.
class _QuestionCard extends StatefulWidget {
  const _QuestionCard({super.key, required this.question});

  final Question question;

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  final _controller = ExpansibleController();
  bool _revealed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(bool open) {
    Wf.tick();
    setState(() => _revealed = open);
  }

  @override
  Widget build(BuildContext context) {
    final duration = Wf.motion(context, Wf.smooth);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        controller: _controller,
        onExpansionChanged: _changed,
        expansionAnimationStyle: AnimationStyle(
          duration: duration,
          reverseDuration: duration,
          curve: Wf.curve,
          reverseCurve: Wf.curve,
        ),
        minTileHeight: 0,
        tilePadding: const EdgeInsets.all(Wf.s4),
        childrenPadding: const EdgeInsets.fromLTRB(Wf.s4, 0, Wf.s4, Wf.s2),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        // The bar and "Hide answer" say what a tap does, no chevron.
        showTrailingIcon: false,
        title: Text(
          widget.question.text,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        // The bar folds away while the answer opens under it.
        subtitle: AnimatedSwitcher(
          duration: duration,
          switchInCurve: Wf.curve,
          switchOutCurve: Wf.curve,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SizeTransition(
              sizeFactor: animation,
              alignment: AlignmentDirectional.topStart,
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.topStart,
            children: [...previous, ?current],
          ),
          child: _revealed
              ? const SizedBox(key: ValueKey('open'), width: double.infinity)
              : const _RevealBar(key: ValueKey('hint')),
        ),
        children: [_Answer(answer: widget.question.answer, onHide: _hide)],
      ),
    );
  }

  void _hide() => _controller.collapse();
}

/// Light bar that says what a tap on the card does.
class _RevealBar extends StatelessWidget {
  const _RevealBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Wf.s3),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: Wf.s3, vertical: Wf.s2),
        decoration: BoxDecoration(
          color: Wf.fillLight,
          borderRadius: BorderRadius.circular(Wf.radiusSm),
        ),
        child: Text(
          'Tap to reveal answer',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: Wf.lapis, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// The answer on a turquoise panel, then "Hide answer". A tap on the panel
/// hides it too.
class _Answer extends StatelessWidget {
  const _Answer({required this.answer, required this.onHide});

  final String answer;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(Wf.radiusSm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: Wf.turquoiseSoft,
          borderRadius: radius,
          child: InkWell(
            onTap: onHide,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(Wf.s4),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ANSWER',
                      style: text.labelMedium?.copyWith(
                        color: Wf.muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: Wf.s1),
                    Text(
                      answer,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Wf.s1),
        TextButton(
          onPressed: onHide,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: Wf.s2),
            textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          child: const Text('Hide answer'),
        ),
      ],
    );
  }
}
