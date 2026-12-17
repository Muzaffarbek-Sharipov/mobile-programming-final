import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';

/// Questions tab of Game Control (wireframe C4): round tabs, draft note and
/// the question + answer list for the selected round.
class QuestionsTab extends ConsumerStatefulWidget {
  const QuestionsTab({super.key, required this.game});

  final Game game;

  @override
  ConsumerState<QuestionsTab> createState() => _QuestionsTabState();
}

class _QuestionsTabState extends ConsumerState<QuestionsTab> {
  int _round = 1;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final game = widget.game;
    final questions = watchQuestionsFor(
      ref,
      game.id,
    ).where((q) => q.round == _round).toList();
    final finished = game.status == GameStatus.finished;

    return Column(
      children: [
        _RoundTabs(
          count: game.roundCount,
          selected: _round,
          onSelected: (r) => setState(() => _round = r),
        ),
        Expanded(
          child: ListView(
            // Bottom padding keeps the last row clear of the FAB.
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              finished
                  ? const WfNote(
                      'Visible to students in Past Questions.',
                      icon: Icons.visibility_outlined,
                    )
                  : const WfNote(
                      'Draft. Hidden from students until the game ends.',
                      icon: Icons.visibility_off_outlined,
                    ),
              WfSectionLabel(
                '${questions.length} questions',
                trailing: TextButton(
                  style: TextButton.styleFrom(foregroundColor: Wf.ink),
                  onPressed: () => showComingSoon(context, 'Bulk add'),
                  child: const Text('Bulk add by paste'),
                ),
              ),
              if (questions.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'No questions for round $_round yet',
                    textAlign: TextAlign.center,
                    style: text.titleMedium,
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        for (final (i, q) in questions.indexed)
                          _QuestionRow(number: i + 1, question: q),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundTabs extends StatelessWidget {
  const _RoundTabs({
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  final int count;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      color: Wf.card,
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var r = 1; r <= count; r++)
                  InkWell(
                    onTap: () => onSelected(r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: r == selected ? Wf.ink : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Text(
                        'Round $r',
                        style: text.titleSmall?.copyWith(
                          fontWeight: r == selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: r == selected ? Wf.ink : Wf.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Add round',
            icon: const Icon(Icons.add),
            onPressed: () => showComingSoon(context, 'Adding rounds'),
          ),
        ],
      ),
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.number, required this.question});

  final int number;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final missing = question.answer.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '$number',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.text,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  missing ? 'Answer missing' : 'Answer: ${question.answer}',
                  style: text.bodyMedium?.copyWith(color: Wf.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          missing
              ? const WfBadge('No answer')
              : const Icon(Icons.drag_handle, color: Wf.ink),
        ],
      ),
    );
  }
}
