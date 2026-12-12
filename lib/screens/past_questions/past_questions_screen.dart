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
/// Uses hard-coded sample data for now; it is swapped for
/// `questionsProvider` / `gamesProvider` later.
class PastQuestionsScreen extends StatelessWidget {
  const PastQuestionsScreen({super.key, this.gameId});

  /// Pre-filter from the Game Page. Not used yet.
  final String? gameId;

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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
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

// Hard-coded for now.
const _sampleGameTitles = {
  'g3': 'Weekly Zakovat #6',
  'g4': 'Weekly Zakovat #5',
};

const _sampleQuestions = [
  Question(
    id: 'q1',
    gameId: 'g3',
    round: 1,
    text: 'Who wrote "Boburnoma"?',
    answer: 'Zahiriddin Muhammad Babur',
  ),
  Question(
    id: 'q2',
    gameId: 'g3',
    round: 1,
    text: 'What is the largest ocean on Earth?',
    answer: 'The Pacific Ocean',
  ),
  Question(
    id: 'q3',
    gameId: 'g3',
    round: 2,
    text: 'Which scholar from Khorezm gave his name to the word "algorithm"?',
    answer: 'Al-Khwarizmi',
  ),
  Question(
    id: 'q4',
    gameId: 'g3',
    round: 2,
    text: 'How many bones are there in an adult human body?',
    answer: '206',
  ),
  Question(
    id: 'q5',
    gameId: 'g4',
    round: 1,
    text:
        'Which ruler and astronomer built an observatory in Samarkand '
        'in the 15th century?',
    answer: 'Ulugh Beg',
  ),
  Question(
    id: 'q6',
    gameId: 'g4',
    round: 1,
    text: 'What is the chemical symbol for gold?',
    answer: 'Au',
  ),
  Question(
    id: 'q7',
    gameId: 'g4',
    round: 2,
    text: 'In which year did Uzbekistan become independent?',
    answer: '1991',
  ),
];
