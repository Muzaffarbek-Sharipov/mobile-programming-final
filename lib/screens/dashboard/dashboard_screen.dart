import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import 'game_tile.dart';
import 'sample_games.dart';
import 'wireframe_style.dart';

/// Coordinator Dashboard (route `/dashboard`, wireframe C1).
///
/// Three tabs of games by status. Uses [sampleGames] until `gamesProvider`
/// is merged; then each tab filters the provider's list instead (Dec 14).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const _tabs = [
    (SampleStatus.upcoming, 'Upcoming', 'No upcoming games'),
    (SampleStatus.live, 'Live', 'No live games'),
    (SampleStatus.finished, 'Finished', 'No finished games'),
  ];

  @override
  Widget build(BuildContext context) {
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
            body: TabBarView(
              children: [
                for (final (status, _, emptyText) in _tabs)
                  _GameList(
                    games: sampleGames
                        .where((g) => g.status == status)
                        .toList(),
                    emptyText: emptyText,
                    footer: status == SampleStatus.live
                        ? const WfNote(
                            'Only one game can be live at a time. '
                            'Students see score changes instantly.',
                          )
                        : null,
                  ),
              ],
            ),
            // TODO(aslbek): open Sobirjon's GameFormSheet once merged (Dec 15).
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

  final List<SampleGame> games;
  final String emptyText;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) return _EmptyState(text: emptyText);

    return ListView(
      // Bottom padding keeps the last card clear of the FAB.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        for (final game in games) ...[
          GameTile(game: game),
          const SizedBox(height: 12),
        ],
        ?footer,
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.event_busy_outlined, size: 48, color: Wf.muted),
            const SizedBox(height: 12),
            Text(
              text,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap "New game" to publish one.',
              style: theme.textTheme.bodyMedium?.copyWith(color: Wf.muted),
            ),
          ],
        ),
      ),
    );
  }
}
