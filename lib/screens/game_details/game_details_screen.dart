import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/info_row.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import '../dashboard/wireframe_style.dart';
import 'confirm_registration_sheet.dart';

/// Game Details (route `/game-details`, wireframes S3 and S4).
///
/// Time, place, spots and rules of one game, the registered teams and a
/// Register button at the bottom. Register shows the confirm sheet first.
class GameDetailsScreen extends ConsumerWidget {
  const GameDetailsScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);
    final game = games.value?.where((g) => g.id == gameId).firstOrNull;

    return WfTheme(
      child: Scaffold(
        appBar: AppBar(
          // chevron like the wireframes and the Game Page
          leading: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(Icons.chevron_left, size: 32),
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                )
              : null,
          title: const Text('Game details'),
        ),
        body: switch (games) {
          AsyncData() when game == null => const EmptyState(
            icon: Icons.search_off,
            message: 'This game is no longer available',
          ),
          AsyncData() => _Details(game: game!),
          AsyncError() => ErrorView(
            message: "Couldn't load the game",
            onRetry: () => ref.invalidate(gamesProvider),
          ),
          _ => const LoadingView(),
        },
        bottomNavigationBar: game == null ? null : _RegisterBar(game: game),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.game});

  final Game game;

  static final _dateTime = DateFormat('EEEE, d MMM · HH:mm');
  static final _deadline = DateFormat('d MMM · HH:mm');

  String _startsIn() {
    final left = game.startTime.difference(DateTime.now());
    if (left.inDays >= 1) {
      return left.inDays == 1
          ? 'Starts tomorrow'
          : 'Starts in ${left.inDays} days';
    }
    if (left.inHours >= 1) return 'Starts in ${left.inHours} h';
    return 'Starts soon';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final myTeam = ref.watch(myTeamProvider);
    final teams = ref.watch(teamsProvider).value ?? const <Team>[];
    final names = {for (final t in teams) t.id: t.name};
    final registered = myTeam != null && game.isRegistered(myTeam.id);
    final count = game.registeredTeamIds.length;
    final badge = StatusChip.badgeFor(game, registered: registered);
    // the wireframes drop the deadline once you are in or the game is full
    final showDeadline = badge == GameBadge.open || badge == GameBadge.closed;

    final note = switch (badge) {
      GameBadge.registered => 'You are in. ${myTeam!.name} is registered.',
      GameBadge.full =>
        'All ${game.teamLimit} spots are taken. '
            'Ask a coordinator if a team drops out.',
      GameBadge.closed => 'Registration for this game is closed.',
      _ => null,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                game.title,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: StatusChip.forGame(game, registered: registered),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (note != null) ...[
          WfNote(note, icon: registered ? Icons.check : null),
          const SizedBox(height: 16),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date and time',
                  value: _dateTime.format(game.startTime),
                ),
                InfoRow(
                  icon: Icons.place_outlined,
                  label: 'Place',
                  value: game.place,
                ),
                InfoRow(
                  icon: Icons.groups_outlined,
                  label: '$count / ${game.teamLimit} teams registered',
                  value: registered ? _startsIn() : null,
                  // registered: "Starts in 5 days" instead of the bar
                  child: registered
                      ? null
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: game.teamLimit == 0
                                ? 0
                                : (count / game.teamLimit).clamp(0.0, 1.0),
                            minHeight: 6,
                          ),
                        ),
                ),
                if (showDeadline)
                  InfoRow(
                    icon: Icons.schedule,
                    label: 'Registration closes',
                    value: _deadline.format(game.regDeadline),
                  ),
              ],
            ),
          ),
        ),
        if (game.rules.isNotEmpty) ...[
          const WfSectionLabel('Rules'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(game.rules, style: text.bodyLarge),
          ),
        ],
        const WfSectionLabel('Registered teams'),
        if (count == 0)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text('No teams yet. Be the first!'),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, id) in game.registeredTeamIds.indexed) ...[
                  if (i > 0) const Divider(),
                  ListTile(
                    leading: Text(
                      '${i + 1}',
                      style: text.titleMedium?.copyWith(color: Wf.muted),
                    ),
                    title: Text(names[id] ?? 'Unknown team'),
                    trailing: id == myTeam?.id
                        ? const WfBadge('Your team')
                        : null,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// The button at the bottom. Its label says why you can't register when
/// you can't (full, closed, not the captain, already in).
class _RegisterBar extends ConsumerStatefulWidget {
  const _RegisterBar({required this.game});

  final Game game;

  @override
  ConsumerState<_RegisterBar> createState() => _RegisterBarState();
}

class _RegisterBarState extends ConsumerState<_RegisterBar> {
  bool _busy = false;

  Game get game => widget.game;

  Future<void> _register() async {
    final me = ref.read(authProvider).value;
    final games = ref.read(gamesProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    if (me == null) return;

    var team = ref.read(myTeamProvider);
    if (team == null) {
      team = await _getTeam();
      if (team == null || !mounted) return;
    }
    if (!team.isCaptain(me.id)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Only the captain can register')),
      );
      return;
    }

    final ok = await showConfirmRegistrationSheet(
      context,
      game: game,
      team: team,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await games.register(game.id);
      messenger.showSnackBar(
        SnackBar(content: Text('You are in! ${team.name} is registered.')),
      );
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // No team yet: explain, then open Team. Creating or joining a team there
  // pops it back here and registration goes on.
  Future<Team?> _getTeam() async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => WfTheme(
        child: AlertDialog(
          title: const Text('You need a team'),
          content: const Text(
            'Create a team or accept an invite first, '
            'then you can register it for this game.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Go to Team'),
            ),
          ],
        ),
      ),
    );
    if (go != true || !mounted) return null;
    final team = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.team,
      arguments: true,
    );
    return team is Team ? team : null;
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authProvider).value;
    final myTeam = ref.watch(myTeamProvider);
    final registered = myTeam != null && game.isRegistered(myTeam.id);

    final (
      String label,
      VoidCallback? onPressed,
      String? hint,
    ) = switch (game.status) {
      GameStatus.live => (
        'Open leaderboard',
        () => Navigator.pushNamed(context, AppRoutes.game, arguments: game.id),
        null,
      ),
      GameStatus.finished => (
        'See results',
        () => Navigator.pushNamed(context, AppRoutes.game, arguments: game.id),
        null,
      ),
      _ when registered => ('Registered ✓', null, null),
      _ when game.isFull => ('Full', null, null),
      _ when !game.isRegistrationOpen => ('Registration closed', null, null),
      _ when me == null => ('Register', null, 'Log in to register.'),
      _ when me.isCoordinator => (
        'Register',
        null,
        'Only students can register.',
      ),
      _ when myTeam != null && !myTeam.isCaptain(me.id) => (
        'Register',
        null,
        'Only the captain can register the team.',
      ),
      _ => (
        'Register',
        _busy ? null : _register,
        'You will see your team before confirming.',
      ),
    };

    final text = Theme.of(context).textTheme;
    return WfBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: _busy
                ? const WfButton('Registering…', onPressed: null)
                : WfButton(label, primary: true, onPressed: onPressed),
          ),
          if (hint != null) ...[
            const SizedBox(height: 8),
            Text(hint, style: text.bodySmall?.copyWith(color: Wf.muted)),
          ],
        ],
      ),
    );
  }
}
