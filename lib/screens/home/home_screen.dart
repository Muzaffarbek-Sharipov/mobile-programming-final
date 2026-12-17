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
            icon: Icons.event_busy_outlined,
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
        if (route != null) Navigator.pushNamed(context, route);
      },
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Team'),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          label: 'Questions',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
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
      padding: const EdgeInsets.only(bottom: 12),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _FilterChips(
          filters: _filters,
          selected: _filter,
          onSelected: (f) => setState(() => _filter = f),
        ),
        const SizedBox(height: 12),
        for (final g in live)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LiveBanner(game: g, onTap: () => _open(g)),
          ),
        if (_filter == null || _filter == GameStatus.upcoming) ...[
          const WfSectionLabel('Upcoming games'),
          if (upcoming.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text('No upcoming games right now.'),
            ),
          for (final g in upcoming) card(g),
        ],
        if (finished.isNotEmpty) ...[
          const WfSectionLabel('Past games'),
          for (final g in finished) card(g),
        ],
        if (nothing != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
            child: Text(nothing),
          ),
      ],
    );
  }
}

/// All / Upcoming / Live / Finished. Black when selected, grey otherwise.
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
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (status, label) in filters)
          ChoiceChip(
            label: Text(label),
            selected: selected == status,
            showCheckmark: false,
            onSelected: (_) => onSelected(status),
            backgroundColor: Wf.fill,
            selectedColor: Wf.ink,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            labelStyle: text?.copyWith(
              fontWeight: FontWeight.w700,
              color: selected == status ? Colors.white : Wf.ink,
            ),
          ),
      ],
    );
  }
}

/// Dark "LIVE · Round 2 in progress" banner with a Leaderboard button.
class _LiveBanner extends StatelessWidget {
  const _LiveBanner({required this.game, required this.onTap});

  final Game game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      color: Wf.ink,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // white on the dark banner, as in the wireframe. Sits
                    // above the title so the row fits on narrow phones.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'LIVE',
                        style: text.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      game.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Round ${game.currentRound} in progress',
                      style: text.bodyMedium?.copyWith(color: Wf.fill),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Wf.ink,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Leaderboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
