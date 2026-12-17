import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/coordinator_data.dart';
import '../dashboard/wireframe_style.dart';
import '../game_form/game_form_sheet.dart';

/// Coordinator actions on a whole game: create, edit, delete, start and
/// switch rounds. Each one asks first where it can't be undone, calls
/// `gamesProvider` and shows the result (or the error) in a SnackBar.
///
/// They read providers through the [BuildContext], so they work from a
/// screen, a sheet's host or a card alike. Each returns whether it went
/// through.

GamesNotifier _games(BuildContext context) => ProviderScope.containerOf(
  context,
  listen: false,
).read(gamesProvider.notifier);

/// Asks a yes / no question in the coordinator style.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => WfTheme(
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          WfButtonRow(
            children: [
              WfButton(
                'Cancel',
                onPressed: () => Navigator.pop(dialogContext, false),
              ),
              WfButton(
                confirm,
                primary: true,
                onPressed: () => Navigator.pop(dialogContext, true),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}

/// "New game": opens the Create Game form.
Future<bool> createGame(BuildContext context) async {
  final saved = await GameFormSheet.show(context);
  if (saved && context.mounted) showDone(context, 'Game published');
  return saved;
}

/// Opens the form in edit mode. Only for upcoming games.
Future<bool> editGame(BuildContext context, Game game) async {
  final saved = await GameFormSheet.show(context, gameId: game.id);
  if (saved && context.mounted) showDone(context, 'Changes saved');
  return saved;
}

/// Deletes the game and its questions after asking. Not while live.
Future<bool> deleteGame(BuildContext context, Game game) async {
  final teams = game.registeredTeamIds.length;
  final ok = await confirmAction(
    context,
    title: 'Delete ${game.title}?',
    message: [
      'The game and its questions are deleted for everyone.',
      if (game.status == GameStatus.upcoming && teams > 0)
        '$teams registered ${teams == 1 ? 'team loses its' : 'teams lose their'} spot.',
      "This can't be undone.",
    ].join(' '),
    confirm: 'Delete',
  );
  if (!ok || !context.mounted) return false;
  try {
    await _games(context).deleteGame(game.id);
  } catch (e) {
    if (context.mounted) showActionError(context, e);
    return false;
  }
  if (context.mounted) showDone(context, '${game.title} deleted');
  return true;
}

/// Starts the game after asking: it goes live, registration closes and
/// students see the leaderboard. [round] is the round it starts in.
Future<bool> startGame(BuildContext context, Game game, {int round = 1}) async {
  final ok = await confirmAction(
    context,
    title: 'Start ${game.title}?',
    message:
        'The game goes live in round $round for every student and '
        'registration closes. '
        '${plural(game.registeredTeamIds.length, 'team')} '
        '${game.registeredTeamIds.length == 1 ? 'is' : 'are'} playing.',
    confirm: 'Start game',
  );
  if (!ok || !context.mounted) return false;
  final games = _games(context);
  try {
    await games.startGame(game.id);
    // startGame always begins in round 1.
    if (round > 1) await games.setRound(game.id, round);
  } catch (e) {
    if (context.mounted) showActionError(context, e);
    return false;
  }
  if (context.mounted) showDone(context, '${game.title} is live');
  return true;
}

/// Moves the live game to [round] after asking. Students see
/// "Round X of Y" change right away.
Future<bool> switchRound(BuildContext context, Game game, int round) async {
  final ok = await confirmAction(
    context,
    title: 'Start round $round?',
    message: round > game.currentRound
        ? 'Students see "Round $round of ${game.roundCount}". Earlier rounds '
              'can still be corrected.'
        : 'The game goes back to round $round. Scores already entered for '
              'later rounds are kept.',
    // Short label: "Start round 3" didn't fit the dialog button.
    confirm: 'Start',
  );
  if (!ok || !context.mounted) return false;
  try {
    await _games(context).setRound(game.id, round);
  } catch (e) {
    if (context.mounted) showActionError(context, e);
    return false;
  }
  if (context.mounted) showDone(context, 'Round $round started');
  return true;
}
