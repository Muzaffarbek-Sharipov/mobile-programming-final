import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import 'control_widgets.dart';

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
    builder: (dialogContext) => WfTheme(
      child: Builder(
        builder: (context) {
          final text = Theme.of(context).textTheme;
          Widget check(String line) => Padding(
            padding: const EdgeInsets.symmetric(vertical: Wf.s1 + 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_rounded, size: 20, color: Wf.turquoise),
                const SizedBox(width: Wf.s3),
                Expanded(
                  child: Text(
                    line,
                    style: text.bodyMedium?.copyWith(color: Wf.muted),
                  ),
                ),
              ],
            ),
          );

          return AlertDialog(
            scrollable: true,
            title: const Text('End this game?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (board.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Wf.s3,
                      vertical: Wf.s2,
                    ),
                    decoration: BoxDecoration(
                      color: Wf.page,
                      borderRadius: BorderRadius.circular(Wf.radius),
                      border: Border.all(color: Wf.line),
                    ),
                    child: Column(
                      children: [
                        for (final entry in board.take(3))
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: Wf.s1 + 2,
                            ),
                            child: Row(
                              children: [
                                RankTile(entry.rank),
                                const SizedBox(width: Wf.s3),
                                Expanded(
                                  child: Text(
                                    entry.teamName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleSmall,
                                  ),
                                ),
                                const SizedBox(width: Wf.s2),
                                Text(
                                  '${entry.total}',
                                  style: text.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: Wf.s3),
                check('The final leaderboard is published to all students.'),
                check('Questions and answers move to Past Questions.'),
                check('Scores are locked once the game ends.'),
              ],
            ),
            actions: dialogActions(
              confirm: 'End game',
              danger: true,
              onCancel: () => Navigator.pop(dialogContext, false),
              onConfirm: () => Navigator.pop(dialogContext, true),
            ),
          );
        },
      ),
    ),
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
