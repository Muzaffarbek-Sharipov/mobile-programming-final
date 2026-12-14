import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data.dart';
import '../models/models.dart';
import 'auth_provider.dart';
import 'games_provider.dart';
import 'repository_providers.dart';

/// Questions the current user may see, sorted by round.
/// Coordinators see all of them, students only those of finished games.
///
/// For one game: `.where((q) => q.gameId == gameId)`.
final questionsProvider =
    StreamNotifierProvider<QuestionsNotifier, List<Question>>(
      QuestionsNotifier.new,
    );

class QuestionsNotifier extends StreamNotifier<List<Question>> {
  QuestionRepository get _repo => ref.read(questionRepositoryProvider);

  @override
  Stream<List<Question>> build() {
    final isCoordinator = ref.watch(
      authProvider.select((user) => user.value?.isCoordinator ?? false),
    );
    final all = ref.watch(questionRepositoryProvider).watchQuestions();
    if (isCoordinator) return all;

    // Firestore rules do this for real later. With the mocks we filter here.
    // A joined string, not a Set: select compares with ==, and two Sets with
    // the same ids are not ==, so every score change rebuilt this provider.
    final finishedKey = ref.watch(
      gamesProvider.select((games) {
        final ids = [
          for (final g in games.value ?? const <Game>[])
            if (g.status == GameStatus.finished) g.id,
        ]..sort();
        return ids.join(',');
      }),
    );
    final finished = finishedKey.isEmpty
        ? <String>{}
        : finishedKey.split(',').toSet();
    return all.map(
      (questions) =>
          questions.where((q) => finished.contains(q.gameId)).toList(),
    );
  }

  /// Adds a question to a game (coordinator). Returns it with its new id.
  Future<Question> addQuestion(Question q) async {
    _check(q);
    return _repo.addQuestion(q);
  }

  /// Saves an edited question or answer (coordinator).
  Future<void> updateQuestion(Question q) async {
    _check(q);
    await _repo.updateQuestion(q);
  }

  /// Deletes a question (coordinator).
  Future<void> deleteQuestion(String id) async {
    _requireCoordinator();
    await _repo.deleteQuestion(id);
  }

  void _check(Question q) {
    _requireCoordinator();
    if (q.text.trim().isEmpty) {
      throw const RepositoryException('Enter the question');
    }
    final game = ref
        .read(gamesProvider)
        .value
        ?.where((g) => g.id == q.gameId)
        .firstOrNull;
    if (game != null && (q.round < 1 || q.round > game.roundCount)) {
      throw RepositoryException('This game has ${game.roundCount} rounds');
    }
  }

  void _requireCoordinator() {
    if (!currentUserOrThrow(ref).isCoordinator) {
      throw const RepositoryException('Only coordinators can do this');
    }
  }
}
