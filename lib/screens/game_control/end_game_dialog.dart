import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';

/// "End this game?" dialog with the top 3 teams (wireframe C6).
///
/// On "End game" it calls `gamesProvider.endGame`: the game moves to
/// Finished, scores lock and questions show in Past Questions. Returns
/// whether the game was ended.
Future<bool> showEndGameDialog(BuildContext context, Game game) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final board = container.read(leaderboardProvider(game.id));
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
              for (final entry in board.take(3))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text('${entry.rank}', style: text.titleMedium),
                      ),
                      Expanded(
                        child: Text(
                          entry.teamName,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text('${entry.total}', style: text.titleMedium),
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

  if (confirmed != true) return false;
  try {
    await container.read(gamesProvider.notifier).endGame(game.id);
  } catch (e) {
    if (context.mounted) showActionError(context, e);
    return false;
  }
  if (context.mounted) {
    showDone(
      context,
      '${game.title} finished. Questions are in Past Questions.',
    );
  }
  return true;
}
