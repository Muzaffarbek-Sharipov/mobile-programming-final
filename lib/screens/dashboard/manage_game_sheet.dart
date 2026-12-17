import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../game_control/game_actions.dart';
import '../game_control/game_control_screen.dart';
import 'coordinator_data.dart';
import 'wireframe_style.dart';

/// "Manage game" bottom sheet from the ⋮ button (wireframe C2): Edit
/// (upcoming only), Duplicate, Registered teams, Questions and Delete (not
/// while live).
///
/// From Game Control pass [onShowTab] so Teams / Questions switch tabs
/// instead of opening the screen again, and [popOnDelete] so a deleted game
/// closes the screen.
Future<void> showManageGameSheet(
  BuildContext context,
  Game game, {
  bool popOnDelete = false,
  ValueChanged<GameControlTab>? onShowTab,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Wf.card,
    isScrollControlled: true,
    // Keep the coordinator look inside the sheet's own route.
    builder: (_) => WfTheme(
      child: _ManageGameSheet(
        game: game,
        host: context,
        popOnDelete: popOnDelete,
        onShowTab: onShowTab,
      ),
    ),
  );
}

class _ManageGameSheet extends ConsumerWidget {
  const _ManageGameSheet({
    required this.game,
    required this.host,
    required this.popOnDelete,
    required this.onShowTab,
  });

  final Game game;
  final bool popOnDelete;
  final ValueChanged<GameControlTab>? onShowTab;

  /// Context of the screen that opened the sheet, used after it closes.
  final BuildContext host;

  static final _date = DateFormat('d MMM');

  void _show(GameControlTab tab) => onShowTab != null
      ? onShowTab!(tab)
      : GameControlScreen.open(host, game.id, tab: tab);

  String get _state => switch (game.status) {
    GameStatus.upcoming when game.isFull => 'Registration full',
    GameStatus.upcoming when !game.isRegistrationOpen => 'Registration closed',
    GameStatus.upcoming => 'Registration open',
    GameStatus.live => 'Live now',
    GameStatus.finished => 'Finished',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final questions = watchQuestionsFor(ref, game.id).length;
    final hidden = game.status == GameStatus.finished
        ? 'visible in Past Questions'
        : 'hidden from students';

    void go(void Function() action) {
      Navigator.pop(context);
      action();
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_date.format(game.startTime)} · $_state',
                    style: text.bodyMedium?.copyWith(color: Wf.muted),
                  ),
                ],
              ),
            ),
            _Item(
              icon: Icons.edit_outlined,
              title: 'Edit game',
              subtitle: 'Until the game starts',
              enabled: game.status == GameStatus.upcoming,
              onTap: () => go(() => editGame(host, game)),
            ),
            _Item(
              icon: Icons.copy_outlined,
              title: 'Duplicate game',
              subtitle: 'Copy details to a new draft',
              onTap: () => go(() => showComingSoon(host, 'Duplicating games')),
            ),
            _Item(
              icon: Icons.group_outlined,
              title: 'Registered teams',
              subtitle: '${game.registeredTeamIds.length} / ${game.teamLimit}',
              onTap: () => go(() => _show(GameControlTab.teams)),
            ),
            _Item(
              icon: Icons.menu_book_outlined,
              title: 'Questions',
              subtitle: '$questions added · $hidden',
              onTap: () => go(() => _show(GameControlTab.questions)),
            ),
            _Item(
              icon: Icons.delete_outline,
              title: 'Delete game',
              subtitle: 'Not available while live',
              enabled: game.status != GameStatus.live,
              onTap: () => go(() async {
                final deleted = await deleteGame(host, game);
                if (deleted && popOnDelete && host.mounted) {
                  Navigator.pop(host);
                }
              }),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      enabled: enabled,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Icon(icon, color: enabled ? Wf.ink : Wf.muted),
      title: Text(
        title,
        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        style: text.bodyMedium?.copyWith(color: Wf.muted),
      ),
      onTap: onTap,
    );
  }
}
