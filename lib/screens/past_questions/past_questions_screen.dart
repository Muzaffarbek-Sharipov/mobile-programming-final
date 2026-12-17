import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../widgets/state_views.dart';
import '../dashboard/wireframe_style.dart';

/// Past Questions (route `/past-questions`): questions and answers of
/// finished games, for practice.
///
/// Questions are grouped by game, then by round. Each question is a card:
/// the question is always visible, the answer slides open after a tap.
///
/// Above the list: search, a game dropdown and a date range. Search and
/// the game narrow the list; the date range only holds its state for now,
/// the sample questions have no dates.
///
/// Uses hard-coded sample data for now; it is swapped for
/// `questionsProvider` / `gamesProvider` later.
class PastQuestionsScreen extends StatefulWidget {
  const PastQuestionsScreen({super.key, this.gameId});

  /// Pre-filter from the Game Page: the game picked in the dropdown when
  /// the screen opens.
  final String? gameId;

  @override
  State<PastQuestionsScreen> createState() => _PastQuestionsScreenState();
}

class _PastQuestionsScreenState extends State<PastQuestionsScreen> {
  final _search = TextEditingController();
  String _query = '';
  late String? _gameId = _sampleGameTitles.containsKey(widget.gameId)
      ? widget.gameId
      : null;
  DateTimeRange? _dates;

  bool get _hasFilters =>
      _query.isNotEmpty || _gameId != null || _dates != null;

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

  bool _matches(Question q) {
    if (_gameId != null && q.gameId != _gameId) return false;
    if (_query.isEmpty) return true;
    return q.text.toLowerCase().contains(_query.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final groups = groupByGameAndRound(
      _sampleQuestions.where(_matches).toList(),
    );
    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('Past Questions')),
        body: ListView(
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
                  value: _gameId,
                  titles: _sampleGameTitles,
                  onChanged: (id) => setState(() => _gameId = id),
                ),
                _DateFilter(range: _dates, onTap: _pickDates),
                if (_hasFilters) _ClearFiltersButton(onPressed: _clearFilters),
              ],
            ),
            const SizedBox(height: Wf.s2),
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Wf.s6),
                child: _sampleQuestions.isEmpty
                    ? const EmptyState(
                        icon: Icons.quiz_rounded,
                        art: WfArtwork.questions,
                        message: 'No past questions yet',
                      )
                    : const EmptyState(
                        icon: Icons.search_rounded,
                        art: WfArtwork.search,
                        message: 'No questions match these filters',
                      ),
              ),
            for (final game in groups) ...[
              WfSectionLabel(_sampleGameTitles[game.gameId] ?? 'Game'),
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
        ),
      ),
    );
  }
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
/// bar; a tap anywhere on the card slides the answer open, with
/// "Hide answer" under it.
class _QuestionCard extends StatefulWidget {
  const _QuestionCard({super.key, required this.question});

  final Question question;

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  bool _revealed = false;

  void _toggle() {
    Wf.tick();
    setState(() => _revealed = !_revealed);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _toggle,
        child: Padding(
          padding: const EdgeInsets.all(Wf.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.question.text, style: text.titleMedium),
              const SizedBox(height: Wf.s3),
              AnimatedSwitcher(
                duration: Wf.motion(context, Wf.smooth),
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
                    ? _Answer(
                        key: const ValueKey('answer'),
                        answer: widget.question.answer,
                        onHide: _toggle,
                      )
                    : const _RevealBar(key: ValueKey('hint')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Light bar that says what a tap on the card does.
class _RevealBar extends StatelessWidget {
  const _RevealBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

/// The answer on a turquoise panel, then "Hide answer".
class _Answer extends StatelessWidget {
  const _Answer({super.key, required this.answer, required this.onHide});

  final String answer;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Wf.s4),
          decoration: BoxDecoration(
            color: Wf.turquoiseSoft,
            borderRadius: BorderRadius.circular(Wf.radiusSm),
          ),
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
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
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

// Hard-coded for now. Ids and titles match the seed games, so a gameId
// from the Game Page picks the right one.
const _sampleGameTitles = {
  'g4': 'Weekly Zakovat #6',
  'g5': 'Weekly Zakovat #5',
};

const _sampleQuestions = [
  Question(
    id: 'q1',
    gameId: 'g4',
    round: 1,
    text: 'Who wrote "Boburnoma"?',
    answer: 'Zahiriddin Muhammad Babur',
  ),
  Question(
    id: 'q2',
    gameId: 'g4',
    round: 1,
    text: 'What is the largest ocean on Earth?',
    answer: 'The Pacific Ocean',
  ),
  Question(
    id: 'q3',
    gameId: 'g4',
    round: 2,
    text: 'Which scholar from Khorezm gave his name to the word "algorithm"?',
    answer: 'Al-Khwarizmi',
  ),
  Question(
    id: 'q4',
    gameId: 'g4',
    round: 2,
    text: 'How many bones are there in an adult human body?',
    answer: '206',
  ),
  Question(
    id: 'q5',
    gameId: 'g5',
    round: 1,
    text:
        'Which ruler and astronomer built an observatory in Samarkand '
        'in the 15th century?',
    answer: 'Ulugh Beg',
  ),
  Question(
    id: 'q6',
    gameId: 'g5',
    round: 1,
    text: 'What is the chemical symbol for gold?',
    answer: 'Au',
  ),
  Question(
    id: 'q7',
    gameId: 'g5',
    round: 2,
    text: 'In which year did Uzbekistan become independent?',
    answer: '1991',
  ),
];
