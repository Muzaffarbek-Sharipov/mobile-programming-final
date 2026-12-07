import 'package:material_ui/material_ui.dart';

/// Create / Edit Game form. Not a route: a bottom sheet opened from the
/// Dashboard that pops `true` when the game is saved. See docs/PLAN.md §4.
///
/// ```dart
/// final saved = await GameFormSheet.show(context);            // create
/// final saved = await GameFormSheet.show(context, gameId: id); // edit
/// ```
class GameFormSheet extends StatelessWidget {
  const GameFormSheet({super.key, this.gameId});

  /// `null` creates a new game, otherwise edits this one.
  final String? gameId;

  static Future<bool> show(BuildContext context, {String? gameId}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => GameFormSheet(gameId: gameId),
    );
    return saved ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            gameId == null ? 'New game' : 'Edit game',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text('Placeholder. The form arrives later in week 1.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
