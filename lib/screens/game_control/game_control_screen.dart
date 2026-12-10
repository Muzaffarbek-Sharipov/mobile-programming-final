import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../dashboard/manage_game_sheet.dart';
import '../dashboard/sample_games.dart';
import '../dashboard/wireframe_style.dart';
import 'end_game_dialog.dart';
import 'questions_tab.dart';
import 'scores_tab.dart';
import 'teams_tab.dart';

enum GameControlTab {
  teams('Teams', 'Registered teams'),
  questions('Questions', 'Questions'),
  scoring('Scoring', 'Scoring');

  const GameControlTab(this.tabLabel, this.title);

  final String tabLabel;
  final String title;
}

/// Game Control (route `/game-control`, wireframes C3–C6).
///
/// One game, three tabs: registered Teams, Questions per round and Scoring.
/// Reads [sampleGames] until `gamesProvider` is merged.
class GameControlScreen extends StatefulWidget {
  const GameControlScreen({super.key, required this.gameId, this.initialTab});

  final String gameId;

  /// Tab to open on. Defaults to Scoring for a live game, Teams otherwise.
  final GameControlTab? initialTab;

  /// Opens Game Control on [tab]. Keeps the `/game-control` route name and
  /// `gameId` argument from docs/PLAN.md §4.
  static Future<void> open(
    BuildContext context,
    String gameId, {
    GameControlTab? tab,
  }) {
    return Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: RouteSettings(name: AppRoutes.gameControl, arguments: gameId),
        builder: (_) => GameControlScreen(gameId: gameId, initialTab: tab),
      ),
    );
  }

  @override
  State<GameControlScreen> createState() => _GameControlScreenState();
}

class _GameControlScreenState extends State<GameControlScreen>
    with SingleTickerProviderStateMixin {
  late final SampleGame? _game = sampleGameById(widget.gameId);

  late final TabController _tabs = TabController(
    length: GameControlTab.values.length,
    vsync: this,
    initialIndex:
        (widget.initialTab ??
                (_game?.status == SampleStatus.live
                    ? GameControlTab.scoring
                    : GameControlTab.teams))
            .index,
  )..addListener(_onTabChanged);

  /// Latest scores from the Scoring tab, for the End game dialog.
  late Map<String, List<int>> _scores = _game?.scores ?? const {};

  GameControlTab get _tab => GameControlTab.values[_tabs.index];

  void _onTabChanged() {
    // Title, actions and FAB depend on the selected tab.
    if (!_tabs.indexIsChanging) setState(() {});
  }

  void _show(GameControlTab tab) => _tabs.animateTo(tab.index);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) {
      return WfTheme(
        child: Scaffold(
          appBar: AppBar(title: const Text('Game Control')),
          body: const Center(child: Text('Game not found')),
        ),
      );
    }

    return WfTheme(
      child: Builder(
        builder: (context) {
          final text = Theme.of(context).textTheme;
          final live = game.status == SampleStatus.live;
          return Scaffold(
            appBar: AppBar(
              titleSpacing: 0,
              toolbarHeight: 64,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge?.copyWith(color: Wf.muted),
                  ),
                  Text(_tab.title),
                ],
              ),
              actions: [
                if (live && _tab == GameControlTab.scoring) ...[
                  const WfBadge('Live', dark: true),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Wf.ink),
                    onPressed: () => showEndGameDialog(context, game, _scores),
                    child: const Text('End game'),
                  ),
                ] else
                  switch (game.status) {
                    SampleStatus.upcoming => const WfBadge('Not started'),
                    SampleStatus.live => const WfBadge('Live', dark: true),
                    SampleStatus.finished => const WfBadge('Finished'),
                  },
                IconButton(
                  tooltip: 'Manage game',
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => showManageGameSheet(context, game),
                ),
              ],
              bottom: TabBar(
                controller: _tabs,
                tabs: [
                  for (final tab in GameControlTab.values)
                    Tab(text: tab.tabLabel),
                ],
              ),
            ),
            body: TabBarView(
              controller: _tabs,
              children: [
                TeamsTab(game: game),
                QuestionsTab(game: game),
                ScoresTab(
                  game: game,
                  onShowTab: _show,
                  onScoresChanged: (scores) => _scores = scores,
                ),
              ],
            ),
            floatingActionButton: _tab == GameControlTab.questions
                ? FloatingActionButton.extended(
                    onPressed: () =>
                        showComingSoon(context, 'Adding questions'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add question'),
                  )
                : null,
          );
        },
      ),
    );
  }
}
