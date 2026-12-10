import '../models/models.dart';

/// The `questions` collection.
abstract class QuestionRepository {
  /// Questions sorted by round. Pass [gameId] to get one game only.
  ///
  /// The Firebase version only returns what the security rules allow:
  /// students see questions of finished games, coordinators see all.
  Stream<List<Question>> watchQuestions({String? gameId});

  /// [question.id] is ignored, the new id is in the returned question.
  Future<Question> addQuestion(Question question);

  Future<void> updateQuestion(Question question);

  Future<void> deleteQuestion(String id);
}
