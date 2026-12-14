import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/wireframe_style.dart';

/// Past Questions (route `/past-questions`): questions and answers of
/// finished games, for practice.
///
/// Laid out after the wireframe "S6 · Past questions", with the same
/// greyscale monospace look as the other screens ([WfTheme]). Questions are
/// grouped by game, then by round. Each question is an [ExpansionTile]: the
/// question is always visible, the answer only after a tap.
///
/// Above the list: search, a game dropdown and a date range. The filters
/// only hold their state for now, the list does not use them yet.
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

  @override
  Widget build(BuildContext context) {
    final groups = groupByGameAndRound(_sampleQuestions);
    return WfTheme(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Past Questions'),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _SearchField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value.trim()),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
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
            const SizedBox(height: 8),
            for (final game in groups) ...[
              WfSectionLabel(_sampleGameTitles[game.gameId] ?? 'Game'),
              for (final round in game.rounds) ...[
                _RoundLabel(round.round),
                for (final question in round.questions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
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

/// White "Search questions" field with a search icon (S6 wireframe).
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
      cursorColor: Wf.ink,
      decoration: const InputDecoration(
        hintText: 'Search questions',
        prefixIcon: Icon(Icons.search),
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
        foregroundColor: Wf.ink,
        textStyle: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      child: const Text('Clear filters'),
    );
  }
}

/// Rounded pill around a filter control: black when the filter is set,
/// grey when it is not.
class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: active ? Wf.ink : Wf.fill,
        borderRadius: BorderRadius.circular(22),
      ),
      child: DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : Wf.ink,
        ),
        child: IconTheme.merge(
          data: IconThemeData(color: active ? Colors.white : Wf.ink),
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
    final text = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700);
    Widget pillLabel(String label) => Center(
      child: ConstrainedBox(
        // The button is as wide as its longest title, so keep that short.
        constraints: const BoxConstraints(maxWidth: 170),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text?.copyWith(color: active ? Colors.white : Wf.ink),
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
          borderRadius: BorderRadius.circular(Wf.radius),
          dropdownColor: Wf.card,
          iconEnabledColor: active ? Colors.white : Wf.ink,
          style: text?.copyWith(color: Wf.ink),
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
        borderRadius: BorderRadius.circular(22),
        child: _FilterPill(
          active: range != null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.date_range, size: 18),
              const SizedBox(width: 8),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: WfBadge('Round $round'),
      ),
    );
  }
}

/// White card with the question. Collapsed it shows a grey
/// "Tap to reveal answer" bar; expanded it shows the answer and
/// "Hide answer".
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        controller: _controller,
        onExpansionChanged: (open) => setState(() => _revealed = open),
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        // The grey bar / "Hide answer" say what a tap does, no chevron.
        showTrailingIcon: false,
        title: Text(
          widget.question.text,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: _revealed
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Wf.fill,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Tap to reveal answer',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Wf.fill,
              borderRadius: BorderRadius.circular(8),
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
                const SizedBox(height: 4),
                Text(
                  widget.question.answer,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _controller.collapse,
              style: TextButton.styleFrom(
                foregroundColor: Wf.ink,
                textStyle: text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Hide answer'),
            ),
          ),
        ],
      ),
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
