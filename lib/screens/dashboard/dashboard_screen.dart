import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/state_views.dart';
import 'game_tile.dart';
import 'wireframe_style.dart';

/// Coordinator Dashboard (route `/dashboard`, wireframe C1).
///
/// Games from [gamesProvider] in three tabs by status. Tapping a game opens
/// Game Control with its id.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const _tabs = [
    (GameStatus.upcoming, 'Upcoming', 'No upcoming games'),
    (GameStatus.live, 'Live', 'No live games'),
    (GameStatus.finished, 'Finished', 'No finished games'),
  ];

  /// Games of one tab. Upcoming and live: soonest first. Finished: most
  /// recent first. [gamesProvider] is already sorted by start time.
  static List<Game> gamesFor(List<Game> games, GameStatus status) {
    final list = [
      for (final g in games)
        if (g.status == status) g,
    ];
    return status == GameStatus.finished ? list.reversed.toList() : list;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);

    return WfTheme(
      child: DefaultTabController(
        length: _tabs.length,
        child: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: const Text('Dashboard'),
              actions: [
                IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.search),
                  onPressed: () => showComingSoon(context, 'Search'),
                ),
                const SizedBox(width: 4),
              ],
              bottom: TabBar(
                tabs: [for (final (_, label, _) in _tabs) Tab(text: label)],
              ),
            ),
            body: switch (games) {
              AsyncData(:final value) => TabBarView(
                children: [
                  for (final (status, _, emptyText) in _tabs)
                    _GameList(
                      games: gamesFor(value, status),
                      emptyText: emptyText,
                      footer: status == GameStatus.live
                          ? const WfNote(
                              'Only one game can be live at a time. '
                              'Students see score changes instantly.',
                            )
                          : null,
                    ),
                ],
              ),
              AsyncError() => ErrorView(
                message: "Couldn't load games",
                onRetry: () => ref.invalidate(gamesProvider),
              ),
              _ => const LoadingView(),
            },
            // TODO(aslbek): open GameFormSheet (Dec 16).
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => showComingSoon(context, 'Create Game form'),
              icon: const Icon(Icons.add),
              label: const Text('New game'),
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: 0,
              onDestinationSelected: (i) {
                switch (i) {
                  case 1:
                    Navigator.pushNamed(context, AppRoutes.pastQuestions);
                  case 2:
                    Navigator.pushNamed(context, AppRoutes.profile);
                }
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  label: 'Games',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  label: 'Questions',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  label: 'Account',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameList extends StatelessWidget {
  const _GameList({required this.games, required this.emptyText, this.footer});

  final List<Game> games;
  final String emptyText;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) {
      return EmptyState(icon: Icons.event_busy_outlined, message: emptyText);
    }

    return ListView(
      // Bottom padding keeps the last card clear of the FAB.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        for (final game in games) ...[
          GameTile(key: ValueKey(game.id), game: game),
          const SizedBox(height: 12),
        ],
        ?footer,
      ],
    );
  }
}
