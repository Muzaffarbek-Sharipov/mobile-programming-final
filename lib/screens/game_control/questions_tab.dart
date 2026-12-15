import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';

/// Questions tab of Game Control (wireframe C4): round tabs, draft note and
/// the question + answer list for the selected round. Swipe a question to
/// the left to delete it; the SnackBar offers Undo.
///
/// The selected round lives in Game Control, so its "Add question" button
/// opens the sheet on the same round.
class QuestionsTab extends ConsumerWidget {
  const QuestionsTab({
    super.key,
    required this.game,
    required this.round,
    required this.onRoundChanged,
  });

  final Game game;
  final int round;
  final ValueChanged<int> onRoundChanged;

  Future<bool> _delete(BuildContext context, WidgetRef ref, Question q) async {
    final notifier = ref.read(questionsProvider.notifier);
    try {
      await notifier.deleteQuestion(q.id);
    } catch (e) {
      if (context.mounted) showActionError(context, e);
      return false;
    }
    if (context.mounted) {
      showDone(
        context,
        'Question deleted',
        action: SnackBarAction(
          label: 'Undo',
          // Comes back with a new id, same round, text and answer.
          onPressed: () => notifier.addQuestion(q).catchError((Object e) {
            if (context.mounted) showActionError(context, e);
            return q;
          }),
        ),
      );
    }
    return true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final questions = watchQuestionsFor(
      ref,
      game.id,
    ).where((q) => q.round == round).toList();
    final finished = game.status == GameStatus.finished;

    return Column(
      children: [
        _RoundTabs(
          count: game.roundCount,
          selected: round,
          onSelected: onRoundChanged,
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
                    'No questions for round $round yet',
                    textAlign: TextAlign.center,
                    style: text.titleMedium,
                  ),
                )
              else ...[
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        for (final (i, q) in questions.indexed)
                          Dismissible(
                            key: ValueKey(q.id),
                            direction: DismissDirection.endToStart,
                            background: const _DeleteBackground(),
                            confirmDismiss: (_) => _delete(context, ref, q),
                            child: _QuestionRow(number: i + 1, question: q),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Swipe a question left to delete it.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(color: Wf.muted),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Wf.ink,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline, color: Colors.white),
          SizedBox(width: 8),
          Text('Delete', style: TextStyle(color: Colors.white)),
        ],
      ),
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
          if (missing) ...[
            const SizedBox(width: 8),
            const WfBadge('No answer'),
          ],
        ],
      ),
    );
  }
}
