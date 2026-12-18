import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/state_views.dart';
import '../dashboard/manage_game_sheet.dart';
import '../dashboard/wireframe_style.dart';
import '../dashboard/coordinator_data.dart';
import 'add_question_sheet.dart';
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
/// One game from [gamesProvider], three tabs: registered Teams, Questions
/// per round and Scoring.
class GameControlScreen extends ConsumerWidget {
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
    // A SnackBar left over from the Dashboard ("… finished") would float
    // over Game Control's bottom bar and swallow taps on Start / Undo.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    return Navigator.push(
      context,
      MaterialPageRoute<void>(
        settings: RouteSettings(name: AppRoutes.gameControl, arguments: gameId),
        builder: (_) => GameControlScreen(gameId: gameId, initialTab: tab),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);
    final game = games.value?.where((g) => g.id == gameId).firstOrNull;

    if (game != null) {
      return _GameControlBody(
        key: ValueKey(gameId),
        game: game,
        initialTab: initialTab,
      );
    }

    // Still loading, failed, or the game is gone (deleted meanwhile).
    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('Game Control')),
        body: switch (games) {
          AsyncData() => const EmptyState(
            icon: Icons.search_off_rounded,
            art: WfArtwork.search,
            message: 'Game not found',
          ),
          AsyncError() => ErrorView(
            message: "Couldn't load the game",
            onRetry: () => ref.invalidate(gamesProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _GameControlBody extends ConsumerStatefulWidget {
  const _GameControlBody({super.key, required this.game, this.initialTab});

  final Game game;
  final GameControlTab? initialTab;

  @override
  ConsumerState<_GameControlBody> createState() => _GameControlBodyState();
}

class _GameControlBodyState extends ConsumerState<_GameControlBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: GameControlTab.values.length,
    vsync: this,
    initialIndex:
        (widget.initialTab ??
                (widget.game.status == GameStatus.live
                    ? GameControlTab.scoring
                    : GameControlTab.teams))
            .index,
  )..addListener(_onTabChanged);

  /// Round picked on the Questions tab; Add question opens on it.
  int _questionsRound = 1;

  GameControlTab get _tab => GameControlTab.values[_tabs.index];

  Future<void> _addQuestion() async {
    final saved = await AddQuestionSheet.show(
      context,
      widget.game,
      round: _questionsRound,
    );
    if (saved > 0 && mounted) {
      showDone(
        context,
        saved == 1 ? 'Question added' : '$saved questions added',
      );
    }
  }

  void _onTabChanged() {
    // The End game action and the FAB depend on the selected tab.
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
    final game = widget.game;

    return WfTheme(
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final live = game.status == GameStatus.live;
          // The tabs keep their main buttons (Start, Undo, Next round) in a
          // bar at the bottom. SnackBars float above that bar instead of
          // covering it for four seconds.
          return Theme(
            data: theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(
                insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              ),
            ),
            child: Scaffold(
              appBar: AppBar(
                titleSpacing: 0,
                toolbarHeight: 68,
                title: _Header(game: game),
                actions: [
                  if (live && _tab == GameControlTab.scoring)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Wf.danger,
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: Wf.s3),
                      ),
                      onPressed: () => showEndGameDialog(context, game),
                      child: const Text('End game'),
                    ),
                  IconButton(
                    tooltip: 'Manage game',
                    icon: const Icon(Icons.more_vert_rounded),
                    onPressed: () => showManageGameSheet(
                      context,
                      game,
                      popOnDelete: true,
                      onShowTab: _show,
                    ),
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
                  QuestionsTab(
                    game: game,
                    round: _questionsRound.clamp(1, game.roundCount),
                    onRoundChanged: (r) => setState(() => _questionsRound = r),
                  ),
                  ScoresTab(game: game, onShowTab: _show),
                ],
              ),
              floatingActionButton: _tab == GameControlTab.questions
                  ? FloatingActionButton.extended(
                      onPressed: _addQuestion,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add question'),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

/// App bar title: the game, then its status and where it is. A live game
/// gets the gold LIVE badge and "Round 2 of 3".
class _Header extends StatelessWidget {
  const _Header({required this.game});

  final Game game;

  static final _when = DateFormat('d MMM · HH:mm');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final apple = Wf.isApple(context);
    final (badge, detail) = switch (game.status) {
      GameStatus.upcoming => (
        const WfBadge('Not started'),
        _when.format(game.startTime),
      ),
      GameStatus.live => (
        const WfBadge('Live'),
        'Round ${game.currentRound.clamp(1, game.roundCount)} '
            'of ${game.roundCount}',
      ),
      GameStatus.finished => (
        const WfBadge('Finished'),
        plural(game.roundCount, 'round'),
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: apple
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          game.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: Wf.s1),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            badge,
            const SizedBox(width: Wf.s2),
            Flexible(
              child: Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelLarge?.copyWith(color: Wf.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
