import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zakovat_club/data/data.dart';
import 'package:zakovat_club/data/mock/mock_repositories.dart';
import 'package:zakovat_club/data/mock/seed_data.dart';
import 'package:zakovat_club/models/models.dart';
import 'package:zakovat_club/providers/providers.dart';
import 'package:zakovat_club/screens/past_questions/past_questions_screen.dart';

/// Question repository that only returns what [stream] makes, for the empty
/// and error states. A new stream on every call: the provider listens again
/// when the games load.
class _FakeQuestions implements QuestionRepository {
  _FakeQuestions(this.stream);

  final Stream<List<Question>> Function() stream;

  @override
  Stream<List<Question>> watchQuestions({String? gameId}) => stream();

  @override
  Future<Question> addQuestion(Question question) => throw UnimplementedError();

  @override
  Future<void> updateQuestion(Question question) => throw UnimplementedError();

  @override
  Future<void> deleteQuestion(String id) => throw UnimplementedError();
}

/// Opens Past Questions on the seed data (g3 live, g4 and g5 finished with
/// questions, g6 finished without), on a phone [width] wide.
Future<void> _pumpScreen(
  WidgetTester tester, {
  String? gameId,
  double width = 360,
  double height = 800,
  List<Override> overrides = const [],
  Duration latency = Duration.zero,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mockStoreProvider.overrideWithValue(MockStore.seeded(latency: latency)),
        ...overrides,
      ],
      child: MaterialApp(home: PastQuestionsScreen(gameId: gameId)),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _inGameFilter(String text) => find.descendant(
  of: find.byKey(const ValueKey('game-filter')),
  matching: find.text(text),
);

void main() {
  test('groupByGameAndRound groups by game, then by round', () {
    Question q(String id, String game, int round) =>
        Question(id: id, gameId: game, round: round, text: id, answer: '');

    final groups = groupByGameAndRound([
      q('a', 'g1', 2),
      q('b', 'g2', 1),
      q('c', 'g1', 1),
      q('d', 'g1', 2),
    ]);

    expect(groups.map((g) => g.gameId), ['g1', 'g2']);
    expect(groups[0].rounds.map((r) => r.round), [1, 2]);
    expect(groups[0].rounds[0].questions.map((q) => q.id), ['c']);
    expect(groups[0].rounds[1].questions.map((q) => q.id), ['a', 'd']);
    expect(groups[1].rounds.single.questions.single.id, 'b');
  });

  group('filterPastQuestions', () {
    Game game(String id, GameStatus status, DateTime start) => Game(
      id: id,
      title: id,
      place: '',
      startTime: start,
      regDeadline: start,
      teamLimit: 10,
      roundCount: 3,
      status: status,
    );

    final games = [
      game('live', GameStatus.live, DateTime(2026, 12, 18, 16)),
      game('old', GameStatus.finished, DateTime(2026, 12, 1, 16)),
      game('new', GameStatus.finished, DateTime(2026, 12, 10, 16)),
      game('soon', GameStatus.upcoming, DateTime(2026, 12, 25, 16)),
    ];
    final questions = [
      const Question(
        id: 'l1',
        gameId: 'live',
        round: 1,
        text: 'Capital of France?',
        answer: 'Paris',
      ),
      const Question(
        id: 'o1',
        gameId: 'old',
        round: 1,
        text: 'Capital of Japan?',
        answer: 'Tokyo',
      ),
      const Question(
        id: 'o2',
        gameId: 'old',
        round: 2,
        text: 'Largest ocean?',
        answer: 'The Pacific',
      ),
      const Question(
        id: 'n1',
        gameId: 'new',
        round: 1,
        text: 'Capital of Uzbekistan?',
        answer: 'Tashkent',
      ),
      const Question(
        id: 's1',
        gameId: 'soon',
        round: 1,
        text: 'Capital of Italy?',
        answer: 'Rome',
      ),
    ];
    List<String> ids(List<Question> qs) => [for (final q in qs) q.id];

    test('keeps only finished games, newest game first', () {
      expect(ids(filterPastQuestions(questions, games)), ['n1', 'o1', 'o2']);
    });

    test('drops questions of games it does not know', () {
      expect(filterPastQuestions(questions, const []), isEmpty);
    });

    test('text search looks at the question and the answer, case ignored', () {
      expect(ids(filterPastQuestions(questions, games, query: 'CAPITAL')), [
        'n1',
        'o1',
      ]);
      expect(ids(filterPastQuestions(questions, games, query: ' pacific ')), [
        'o2',
      ]);
      // Live and upcoming games never match, even by text.
      expect(filterPastQuestions(questions, games, query: 'paris'), isEmpty);
    });

    test('game filter', () {
      expect(ids(filterPastQuestions(questions, games, gameId: 'old')), [
        'o1',
        'o2',
      ]);
      expect(filterPastQuestions(questions, games, gameId: 'live'), isEmpty);
    });

    test('date range includes both end days', () {
      DateTimeRange range(int from, int to) => DateTimeRange(
        start: DateTime(2026, 12, from),
        end: DateTime(2026, 12, to),
      );

      expect(ids(filterPastQuestions(questions, games, dates: range(10, 10))), [
        'n1',
      ]);
      expect(ids(filterPastQuestions(questions, games, dates: range(1, 9))), [
        'o1',
        'o2',
      ]);
      expect(
        filterPastQuestions(questions, games, dates: range(2, 9)),
        isEmpty,
      );
    });

    test('filters combine', () {
      final range = DateTimeRange(
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 12, 31),
      );
      expect(
        ids(
          filterPastQuestions(
            questions,
            games,
            query: 'capital',
            gameId: 'old',
            dates: range,
          ),
        ),
        ['o1'],
      );
      expect(
        filterPastQuestions(
          questions,
          games,
          query: 'ocean',
          gameId: 'new',
          dates: range,
        ),
        isEmpty,
      );
    });
  });

  testWidgets('only finished games, grouped, answers hidden until tapped', (
    tester,
  ) async {
    await _pumpScreen(tester, height: 1600);

    // Newest finished game first. The live game (g3) and the finished game
    // without questions (g6) are not there.
    expect(find.text('WEEKLY ZAKOVAT #6'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('WEEKLY ZAKOVAT #6')).dy,
      lessThan(tester.getTopLeft(find.text('ROUND 2').first).dy),
    );
    expect(find.text('NUU ZAKOVAT CUP: AUTUMN FINAL'), findsNothing);
    expect(find.text('Who wrote "Boburnoma"?'), findsNothing);
    expect(find.text('FACULTY FRIENDLY'), findsNothing);

    final first = find.textContaining('Which ruler and astronomer');
    expect(first, findsOneWidget);
    expect(find.text('Ulugh Beg'), findsNothing);
    expect(find.text('ANSWER'), findsNothing);

    // Tap to reveal the first answer only.
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(find.text('Ulugh Beg'), findsOneWidget);
    expect(find.text('The Aral Sea'), findsNothing);

    // Hide it again.
    await tester.tap(find.text('Hide answer'));
    await tester.pumpAndSettle();
    expect(find.text('Ulugh Beg'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a game that ends shows up without reopening the screen', (
    tester,
  ) async {
    await _pumpScreen(tester, height: 1600);
    expect(find.text('Who wrote "Boburnoma"?'), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PastQuestionsScreen)),
    );
    await container.read(authProvider.notifier).signIn('100001', Seed.password);
    await tester.pumpAndSettle();
    await container.read(gamesProvider.notifier).endGame('g3');
    await container.read(authProvider.notifier).signOut();
    await tester.pumpAndSettle();

    expect(find.text('NUU ZAKOVAT CUP: AUTUMN FINAL'), findsOneWidget);
    expect(find.text('Who wrote "Boburnoma"?'), findsOneWidget);
  });

  group('filters', () {
    testWidgets('search, game and date controls are shown', (tester) async {
      await _pumpScreen(tester);

      expect(find.widgetWithText(TextField, 'Search questions'), findsOne);
      expect(find.text('Game · All'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Clear filters'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search narrows the list, Clear filters brings it back', (
      tester,
    ) async {
      await _pumpScreen(tester, height: 1600);

      await tester.enterText(find.byType(TextField), 'samarkand');
      await tester.pump();
      // In the question text (game #6 round 1, game #5 round 2) and in an
      // answer (game #6 round 3).
      expect(find.textContaining('Which ruler and astronomer'), findsOne);
      expect(find.textContaining('Which ancient trade route'), findsOne);
      expect(find.text('In which city is the Registan square?'), findsOne);
      expect(find.byType(ExpansionTile), findsNWidgets(3));
      expect(find.text('What is the smallest prime number?'), findsNothing);
      expect(find.text('Clear filters'), findsOneWidget);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('samarkand'), findsNothing);
      expect(find.text('What is the smallest prime number?'), findsOne);
      expect(find.text('Clear filters'), findsNothing);
    });

    testWidgets('game dropdown shows one game; with search they combine', (
      tester,
    ) async {
      await _pumpScreen(tester, height: 1600);

      await tester.tap(find.byKey(const ValueKey('game-filter')));
      await tester.pumpAndSettle();
      // Only finished games with questions are in the list.
      expect(find.text('Faculty Friendly'), findsNothing);
      expect(find.text('NUU Zakovat Cup: Autumn Final'), findsNothing);
      await tester.tap(find.text('Weekly Zakovat #5').last);
      await tester.pumpAndSettle();

      expect(_inGameFilter('Weekly Zakovat #5'), findsOneWidget);
      expect(find.text('WEEKLY ZAKOVAT #5'), findsOneWidget);
      expect(find.text('WEEKLY ZAKOVAT #6'), findsNothing);

      // "Registan" is only in game #6, so nothing is left.
      await tester.enterText(find.byType(TextField), 'registan');
      await tester.pump();
      expect(find.text('No questions match these filters'), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNothing);

      // "silk" is in game #5.
      await tester.enterText(find.byType(TextField), 'silk');
      await tester.pump();
      expect(
        find.text(
          'Which ancient trade route passed through Samarkand and '
          'Bukhara?',
        ),
        findsOneWidget,
      );
      expect(find.byType(ExpansionTile), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a gameId from the Game Page picks that game', (tester) async {
      await _pumpScreen(tester, gameId: 'g4');

      expect(_inGameFilter('Weekly Zakovat #6'), findsOneWidget);
      expect(find.text('Game · All'), findsNothing);
      expect(find.text('Clear filters'), findsOneWidget);
      expect(find.text('WEEKLY ZAKOVAT #5'), findsNothing);
    });

    testWidgets('a gameId of a game that is not finished is ignored', (
      tester,
    ) async {
      await _pumpScreen(tester, gameId: 'g3');

      expect(find.text('Game · All'), findsOneWidget);
      expect(find.text('Clear filters'), findsNothing);
      expect(find.text('WEEKLY ZAKOVAT #6'), findsOneWidget);
    });

    testWidgets('Date opens the date range picker', (tester) async {
      // The picker's own header needs more room than a phone with the wide
      // test font.
      await _pumpScreen(tester, width: 480);

      await tester.tap(find.text('Date'));
      await tester.pumpAndSettle();
      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      expect(find.text('Games played between'), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('spinner while loading', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mockStoreProvider.overrideWithValue(
              MockStore.seeded(latency: const Duration(seconds: 1)),
            ),
          ],
          child: const MaterialApp(home: PastQuestionsScreen()),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('WEEKLY ZAKOVAT #6'), findsOneWidget);
    });

    testWidgets('empty state when no game has ended yet', (tester) async {
      await _pumpScreen(
        tester,
        overrides: [
          questionRepositoryProvider.overrideWithValue(
            _FakeQuestions(() => Stream.value(const [])),
          ),
        ],
      );

      expect(find.textContaining('No past questions yet'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('error state with Retry', (tester) async {
      await _pumpScreen(
        tester,
        overrides: [
          questionRepositoryProvider.overrideWithValue(
            _FakeQuestions(() => Stream.error(Exception('offline'))),
          ),
        ],
      );

      expect(find.text('Could not load past questions'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);
    });
  });
}
