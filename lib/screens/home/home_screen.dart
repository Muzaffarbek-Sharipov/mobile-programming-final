import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/game_card.dart';
import '../../widgets/state_views.dart';
import '../dashboard/wireframe_style.dart';

/// Student Home (route `/home`, wireframe "S3 · Home").
///
/// Live game on top, then upcoming games by start time, then past games.
/// Upcoming games open Game Details, live and finished ones the Game Page.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);

    return WfTheme(
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Games'),
        ),
        body: switch (games) {
          AsyncData(:final value) when value.isEmpty => const EmptyState(
            icon: Icons.event_busy_rounded,
            art: WfArtwork.games,
            message: 'No games yet.\nCheck back soon!',
          ),
          AsyncData(:final value) => _GameList(games: value),
          AsyncError() => ErrorView(
            message: "Couldn't load games",
            onRetry: () => ref.invalidate(gamesProvider),
          ),
          _ => const LoadingView(),
        },
        bottomNavigationBar: const _HomeNavBar(),
      ),
    );
  }
}

/// Home / Team / Questions / Profile, like the bottom bar in the wireframes.
/// Home is the root, the other tabs are pushed on top of it.
class _HomeNavBar extends StatelessWidget {
  const _HomeNavBar();

  static const _routes = [
    null,
    AppRoutes.team,
    AppRoutes.pastQuestions,
    AppRoutes.profile,
  ];

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: 0,
      onDestinationSelected: (i) {
        final route = _routes[i];
        if (route != null) {
          Wf.tick();
          Navigator.pushNamed(context, route);
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.groups_outlined),
          selectedIcon: Icon(Icons.groups_rounded),
          label: 'Team',
        ),
        NavigationDestination(
          icon: Icon(Icons.quiz_outlined),
          selectedIcon: Icon(Icons.quiz_rounded),
          label: 'Questions',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile',
        ),
      ],
    );
  }
}

class _GameList extends ConsumerStatefulWidget {
  const _GameList({required this.games});

  final List<Game> games;

  @override
  ConsumerState<_GameList> createState() => _GameListState();
}

class _GameListState extends ConsumerState<_GameList> {
  // null = All
  GameStatus? _filter;

  // the live card slides in once, not again on every filter change
  var _filtered = false;

  static const _filters = [
    (null, 'All'),
    (GameStatus.upcoming, 'Upcoming'),
    (GameStatus.live, 'Live'),
    (GameStatus.finished, 'Finished'),
  ];

  List<Game> _with(GameStatus status) {
    if (_filter != null && _filter != status) return const [];
    return widget.games.where((g) => g.status == status).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  void _open(Game game) {
    Navigator.pushNamed(
      context,
      game.status == GameStatus.upcoming
          ? AppRoutes.gameDetails
          : AppRoutes.game,
      arguments: game.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final myTeamId = ref.watch(myTeamProvider)?.id;
    final live = _with(GameStatus.live);
    final upcoming = _with(GameStatus.upcoming);
    final finished = _with(GameStatus.finished).reversed.toList();

    Widget card(Game g) => Padding(
      padding: const EdgeInsets.only(bottom: Wf.s3),
      child: GameCard(
        key: ValueKey(g.id),
        game: g,
        registered: myTeamId != null && g.isRegistered(myTeamId),
        onTap: () => _open(g),
      ),
    );

    final nothing = switch (_filter) {
      GameStatus.live when live.isEmpty => 'No live game right now.',
      GameStatus.finished when finished.isEmpty => 'No finished games yet.',
      _ => null,
    };

    final content = Column(
      key: ValueKey(_filter),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in live)
          Padding(
            padding: const EdgeInsets.only(top: Wf.s1, bottom: Wf.s2),
            child: _filtered
                ? _LiveHero(game: g, onTap: () => _open(g))
                : WfReveal(
                    child: _LiveHero(game: g, onTap: () => _open(g)),
                  ),
          ),
        if (_filter == null || _filter == GameStatus.upcoming) ...[
          const WfSectionLabel('Upcoming games'),
          if (upcoming.isEmpty)
            _filter == null
                ? const _InlineEmpty('No upcoming games right now.')
                : const EmptyState(
                    icon: Icons.event_busy_rounded,
                    art: WfArtwork.games,
                    message: 'No upcoming games right now.',
                  ),
          for (final g in upcoming) card(g),
        ],
        if (finished.isNotEmpty) ...[
          const WfSectionLabel('Past games'),
          for (final g in finished) card(g),
        ],
        if (nothing != null)
          EmptyState(
            icon: Icons.search_off_rounded,
            art: WfArtwork.search,
            message: nothing,
          ),
      ],
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(Wf.s4, Wf.s2, Wf.s4, Wf.s6),
      children: [
        _FilterChips(
          filters: _filters,
          selected: _filter,
          onSelected: (f) {
            if (f == _filter) return;
            Wf.tick();
            setState(() {
              _filter = f;
              _filtered = true;
            });
          },
        ),
        const SizedBox(height: Wf.s2),
        // a quick cross-fade when the filter changes
        AnimatedSwitcher(
          duration: Wf.motion(context, Wf.smooth),
          switchInCurve: Wf.curve,
          switchOutCurve: Wf.curve,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          child: content,
        ),
      ],
    );
  }
}

/// All / Upcoming / Live / Finished, drawn with the theme's chips.
class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<(GameStatus?, String)> filters;
  final GameStatus? selected;
  final ValueChanged<GameStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.labelLarge;
    return Wrap(
      spacing: Wf.s2,
      runSpacing: Wf.s2,
      children: [
        for (final (status, label) in filters)
          ChoiceChip(
            label: Text(label),
            selected: selected == status,
            showCheckmark: false,
            onSelected: (_) => onSelected(status),
            side: BorderSide(color: selected == status ? Wf.lapis : Wf.line),
            labelStyle: text?.copyWith(
              fontWeight: selected == status
                  ? FontWeight.w700
                  : FontWeight.w600,
              color: selected == status ? Wf.lapis : Wf.ink,
            ),
          ),
      ],
    );
  }
}

/// Small muted line for an empty section inside the list.
class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Wf.s3),
      padding: const EdgeInsets.all(Wf.s4),
      decoration: BoxDecoration(
        color: Wf.fillLight,
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Wf.muted),
      ),
    );
  }
}

/// The live game: the screen's one hero card, with the round progress and
/// a gold Leaderboard button.
class _LiveHero extends StatelessWidget {
  const _LiveHero({required this.game, required this.onTap});

  final Game game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return WfHero(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WfBadge('Live'),
          const SizedBox(height: Wf.s3),
          Text(
            game.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: Wf.s1),
          Text(
            'Round ${game.currentRound} in progress',
            style: text.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
          if (game.roundCount > 0) ...[
            const SizedBox(height: Wf.s3),
            _RoundTrack(current: game.currentRound, count: game.roundCount),
          ],
          const SizedBox(height: Wf.s4),
          SizedBox(
            width: double.infinity,
            child: WfPressable(
              child: FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: Wf.gold,
                  foregroundColor: Wf.ink,
                  minimumSize: const Size(0, 48),
                ),
                child: const Text(
                  'Leaderboard',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// One short bar per round: done rounds light, the current one gold.
class _RoundTrack extends StatelessWidget {
  const _RoundTrack({required this.current, required this.count});

  final int current;
  final int count;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: Wf.s1),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: switch (i + 1) {
                    final r when r == current => Wf.gold,
                    final r when r < current => Colors.white.withValues(
                      alpha: 0.7,
                    ),
                    _ => Colors.white.withValues(alpha: 0.18),
                  },
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
