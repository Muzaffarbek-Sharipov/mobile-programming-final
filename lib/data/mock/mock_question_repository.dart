import '../../models/models.dart';
import '../question_repository.dart';
import '../repository_exception.dart';
import 'mock_store.dart';

/// Returns every question. Hiding questions of unfinished games from
/// students is done by Firestore rules later, and by questionsProvider
/// while we're on mocks.
class MockQuestionRepository implements QuestionRepository {
  MockQuestionRepository(this._store);

  final MockStore _store;

  @override
  Stream<List<Question>> watchQuestions({String? gameId}) => _store.watch(
    () =>
        _store.questions.values
            .where((q) => gameId == null || q.gameId == gameId)
            .toList()
          ..sort((a, b) => a.round.compareTo(b.round)),
  );

  @override
  Future<Question> addQuestion(Question question) async {
    await _store.delay();
    if (!_store.games.containsKey(question.gameId)) {
      throw const RepositoryException('Game not found');
    }
    final created = Question(
      id: _store.newId('q'),
      gameId: question.gameId,
      round: question.round,
      text: question.text.trim(),
      answer: question.answer.trim(),
    );
    _store.questions[created.id] = created;
    _store.notify();
    return created;
  }

  @override
  Future<void> updateQuestion(Question question) async {
    await _store.delay();
    if (!_store.questions.containsKey(question.id)) {
      throw const RepositoryException('Question not found');
    }
    _store.questions[question.id] = question;
    _store.notify();
  }

  @override
  Future<void> deleteQuestion(String id) async {
    await _store.delay();
    _store.questions.remove(id);
    _store.notify();
  }
}
