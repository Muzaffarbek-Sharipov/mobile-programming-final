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
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Wf.radiusXl)),
    ),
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
        padding: const EdgeInsets.fromLTRB(Wf.s3, 0, Wf.s3, Wf.s3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Wf.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(game.title, style: text.headlineSmall),
                  const SizedBox(height: Wf.s1),
                  Text(
                    '${_date.format(game.startTime)} · $_state',
                    style: text.bodyMedium?.copyWith(color: Wf.muted),
                  ),
                ],
              ),
            ),
            const _Label('Game'),
            _Item(
              icon: Icons.edit_rounded,
              title: 'Edit game',
              subtitle: 'Until the game starts',
              opens: true,
              enabled: game.status == GameStatus.upcoming,
              onTap: () => go(() => editGame(host, game)),
            ),
            _Item(
              icon: Icons.content_copy_rounded,
              title: 'Duplicate game',
              subtitle: 'Copy details to a new draft',
              onTap: () => go(() => showComingSoon(host, 'Duplicating games')),
            ),
            const _Label('Teams and questions'),
            _Item(
              icon: Icons.groups_rounded,
              title: 'Registered teams',
              subtitle: '${game.registeredTeamIds.length} / ${game.teamLimit}',
              opens: true,
              onTap: () => go(() => _show(GameControlTab.teams)),
            ),
            _Item(
              icon: Icons.menu_book_rounded,
              title: 'Questions',
              subtitle: '$questions added · $hidden',
              opens: true,
              onTap: () => go(() => _show(GameControlTab.questions)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Wf.s3, vertical: Wf.s3),
              child: Divider(),
            ),
            _Item(
              icon: Icons.delete_outline_rounded,
              title: 'Delete game',
              subtitle: 'Not available while live',
              danger: true,
              enabled: game.status != GameStatus.live,
              onTap: () => go(() async {
                final deleted = await deleteGame(host, game);
                if (deleted && popOnDelete && host.mounted) {
                  Navigator.pop(host);
                }
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Wf.s2),
    child: WfSectionLabel(text),
  );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
    this.opens = false,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  /// Shows a chevron: the row opens another screen or sheet.
  final bool opens;

  /// Red tile, for the row that deletes.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (Color fg, Color bg) = switch ((enabled, danger)) {
      (false, _) => (Wf.muted, Wf.fillLight),
      (true, true) => (Wf.danger, Wf.dangerSoft),
      (true, false) => (Wf.lapis, Wf.lapisSoft),
    };

    return ListTile(
      enabled: enabled,
      contentPadding: const EdgeInsets.symmetric(horizontal: Wf.s3),
      minVerticalPadding: Wf.s3,
      leading: WfIconTile(icon, color: fg, background: bg),
      // explicit colours: the tile theme would paint both lines ink
      title: Text(
        title,
        style: text.titleMedium?.copyWith(
          color: !enabled ? Wf.muted : (danger ? Wf.danger : Wf.ink),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: text.bodyMedium?.copyWith(
          color: enabled ? Wf.muted : Wf.muted.withValues(alpha: 0.7),
        ),
      ),
      trailing: opens && enabled
          ? const Icon(Icons.chevron_right_rounded, color: Wf.muted)
          : null,
      onTap: onTap,
    );
  }
}
