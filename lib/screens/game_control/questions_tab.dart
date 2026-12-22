import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/state_views.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import 'control_widgets.dart';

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

    return ListView(
      // Bottom padding keeps the last row clear of the FAB.
      padding: const EdgeInsets.fromLTRB(Wf.s4, Wf.s4, Wf.s4, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: RoundPicker(
                count: game.roundCount,
                selected: round,
                onSelected: onRoundChanged,
              ),
            ),
            const SizedBox(width: Wf.s2),
            IconButton(
              tooltip: 'Add round',
              style: IconButton.styleFrom(
                backgroundColor: Wf.fill,
                foregroundColor: Wf.ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Wf.radius),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              onPressed: () => showComingSoon(context, 'Adding rounds'),
            ),
          ],
        ),
        const SizedBox(height: Wf.s4),
        finished
            ? const WfNote(
                'Visible to students in Past Questions.',
                icon: Icons.visibility_rounded,
              )
            : const WfNote(
                'Draft. Hidden from students until the game ends.',
                icon: Icons.visibility_off_rounded,
              ),
        WfSectionLabel(
          plural(questions.length, 'question'),
          trailing: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 40)),
            onPressed: () => showComingSoon(context, 'Bulk add'),
            child: const Text('Bulk add by paste'),
          ),
        ),
        if (questions.isEmpty)
          SizedBox(
            height: 280,
            child: EmptyState(
              icon: Icons.quiz_rounded,
              art: WfArtwork.questions,
              message: 'No questions for round $round yet',
            ),
          )
        else ...[
          for (final (i, q) in questions.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: Wf.s3),
              child: ClipRRect(
                // Clips the red swipe background to the card's corners.
                borderRadius: BorderRadius.circular(Wf.radius),
                child: Dismissible(
                  key: ValueKey(q.id),
                  direction: DismissDirection.endToStart,
                  background: const _DeleteBackground(),
                  confirmDismiss: (_) => _delete(context, ref, q),
                  child: _QuestionCard(number: i + 1, question: q),
                ),
              ),
            ),
          Text(
            'Swipe a question left to delete it.',
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: Wf.muted),
          ),
        ],
      ],
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Wf.danger,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: Wf.s6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.delete_rounded, color: Colors.white),
          const SizedBox(width: Wf.s2),
          Text(
            'Delete',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.number, required this.question});

  final int number;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final missing = question.answer.isEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Wf.s4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Wf.lapisSoft,
                borderRadius: BorderRadius.circular(Wf.radiusSm),
              ),
              child: Text(
                '$number',
                style: text.labelLarge?.copyWith(
                  color: Wf.lapis,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: Wf.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(question.text, style: text.titleSmall),
                  const SizedBox(height: Wf.s2),
                  Text(
                    missing ? 'Answer missing' : 'Answer: ${question.answer}',
                    style: text.bodyMedium?.copyWith(
                      color: missing ? Wf.danger : Wf.muted,
                      fontWeight: missing ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
            if (missing) ...[
              const SizedBox(width: Wf.s2),
              const WfBadge('No answer'),
            ],
          ],
        ),
      ),
    );
  }
}
