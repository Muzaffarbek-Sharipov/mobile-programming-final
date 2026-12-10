class Question {
  final String id;
  final String gameId;
  final int round;
  final String text;
  final String answer;

  const Question({
    required this.id,
    required this.gameId,
    required this.round,
    required this.text,
    required this.answer,
  });

  Question copyWith({
    String? gameId,
    int? round,
    String? text,
    String? answer,
  }) {
    return Question(
      id: id,
      gameId: gameId ?? this.gameId,
      round: round ?? this.round,
      text: text ?? this.text,
      answer: answer ?? this.answer,
    );
  }

  Map<String, dynamic> toMap() => {
    'gameId': gameId,
    'round': round,
    'text': text,
    'answer': answer,
  };

  factory Question.fromMap(String id, Map<String, dynamic> map) {
    return Question(
      id: id,
      gameId: map['gameId'] as String? ?? '',
      round: (map['round'] as num?)?.toInt() ?? 1,
      text: map['text'] as String? ?? '',
      answer: map['answer'] as String? ?? '',
    );
  }

  @override
  String toString() => 'Question($id, game $gameId, round $round)';
}
