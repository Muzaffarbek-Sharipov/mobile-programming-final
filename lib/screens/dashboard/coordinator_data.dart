import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

/// Small helpers shared by the Dashboard and Game Control.

/// Teams by id, from [teamsProvider]. Empty while loading.
Map<String, Team> watchTeamsById(WidgetRef ref) => {
  for (final t in ref.watch(teamsProvider).value ?? const <Team>[]) t.id: t,
};

/// Questions of one game, from [questionsProvider], sorted by round.
List<Question> watchQuestionsFor(WidgetRef ref, String gameId) => [
  for (final q in ref.watch(questionsProvider).value ?? const <Question>[])
    if (q.gameId == gameId) q,
]..sort((a, b) => a.round.compareTo(b.round));

/// Shows a notifier error in a SnackBar. [RepositoryException] messages are
/// written for users; anything else gets a generic line.
void showActionError(BuildContext context, Object error) {
  final message = error is RepositoryException
      ? error.message
      : 'Something went wrong, try again';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// "1 team", "3 teams". [many] defaults to [one] + "s".
String plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : (many ?? '${one}s')}';

/// Shows a short confirmation in a SnackBar.
void showDone(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));
}
