import 'package:material_ui/material_ui.dart';

import '../dashboard/sample_games.dart';
import '../dashboard/wireframe_style.dart';

/// "End this game?" dialog with the top 3 teams (wireframe C6).
///
/// TODO(aslbek): call `gamesProvider.endGame` on confirm (Dec 23).
Future<void> showEndGameDialog(
  BuildContext context,
  SampleGame game,
  Map<String, List<int>> scores,
) async {
  int total(String id) => (scores[id] ?? const []).fold(0, (a, b) => a + b);
  final top = [...game.registeredTeamIds]
    ..sort((a, b) => total(b).compareTo(total(a)));

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final text = Theme.of(dialogContext).textTheme;
      Widget check(String line) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                line,
                style: text.bodyMedium?.copyWith(color: Wf.muted),
              ),
            ),
          ],
        ),
      );

      return WfTheme(
        child: AlertDialog(
          title: const Text('End this game?'),
          titleTextStyle: text.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, id) in top.take(3).indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text('${i + 1}', style: text.titleMedium),
                      ),
                      Expanded(
                        child: Text(
                          sampleTeamById(id)?.name ?? id,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text('${total(id)}', style: text.titleMedium),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              check('The final leaderboard is published to all students.'),
              check('Questions and answers move to Past Questions.'),
              check('Scores are locked once the game ends.'),
            ],
          ),
          actions: [
            WfButtonRow(
              children: [
                WfButton(
                  'Cancel',
                  onPressed: () => Navigator.pop(dialogContext, false),
                ),
                WfButton(
                  'End game',
                  primary: true,
                  onPressed: () => Navigator.pop(dialogContext, true),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );

  if (confirmed == true && context.mounted) {
    showComingSoon(context, 'Ending the game');
  }
}
