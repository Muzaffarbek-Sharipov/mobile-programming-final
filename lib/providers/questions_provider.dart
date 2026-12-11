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
    final finished = ref.watch(
      gamesProvider.select(
        (games) => {
          for (final g in games.value ?? const <Game>[])
            if (g.status == GameStatus.finished) g.id,
        },
      ),
    );
    return all.map(
      (questions) =>
          questions.where((q) => finished.contains(q.gameId)).toList(),
    );
  }

  /// Adds a question to a game (coordinator). Returns it with its new id.
  Future<Question> addQuestion(Question q) => _repo.addQuestion(q);

  /// Saves an edited question or answer.
  Future<void> updateQuestion(Question q) => _repo.updateQuestion(q);

  /// Deletes a question.
  Future<void> deleteQuestion(String id) => _repo.deleteQuestion(id);
}
