import 'enums.dart';

class Game {
  final String id;
  final String title;
  final String place;
  final String rules;
  final DateTime startTime;
  final DateTime regDeadline;
  final int teamLimit;
  final int roundCount;
  final int currentRound; // 0 until the game starts
  final GameStatus status;
  final List<String> registeredTeamIds;

  // teamId -> points per round, scores['t1'][0] is round 1
  final Map<String, List<int>> scores;

  const Game({
    required this.id,
    required this.title,
    required this.place,
    this.rules = '',
    required this.startTime,
    required this.regDeadline,
    required this.teamLimit,
    required this.roundCount,
    this.currentRound = 0,
    this.status = GameStatus.upcoming,
    this.registeredTeamIds = const [],
    this.scores = const {},
  });

  int get spotsLeft {
    final left = teamLimit - registeredTeamIds.length;
    return left < 0 ? 0 : left;
  }

  bool get isFull => spotsLeft == 0;

  bool get isRegistrationOpen => registrationOpenAt(DateTime.now());

  // Same as isRegistrationOpen but with a fixed time, handy in tests.
  bool registrationOpenAt(DateTime now) {
    return status == GameStatus.upcoming &&
        !isFull &&
        now.isBefore(regDeadline);
  }

  bool isRegistered(String teamId) => registeredTeamIds.contains(teamId);

  int totalFor(String teamId) {
    final rounds = scores[teamId];
    if (rounds == null) return 0;
    return rounds.fold(0, (sum, points) => sum + points);
  }

  Game copyWith({
    String? title,
    String? place,
    String? rules,
    DateTime? startTime,
    DateTime? regDeadline,
    int? teamLimit,
    int? roundCount,
    int? currentRound,
    GameStatus? status,
    List<String>? registeredTeamIds,
    Map<String, List<int>>? scores,
  }) {
    return Game(
      id: id,
      title: title ?? this.title,
      place: place ?? this.place,
      rules: rules ?? this.rules,
      startTime: startTime ?? this.startTime,
      regDeadline: regDeadline ?? this.regDeadline,
      teamLimit: teamLimit ?? this.teamLimit,
      roundCount: roundCount ?? this.roundCount,
      currentRound: currentRound ?? this.currentRound,
      status: status ?? this.status,
      registeredTeamIds: registeredTeamIds ?? this.registeredTeamIds,
      scores: scores ?? this.scores,
    );
  }

  // DateTime goes in as is, Firestore turns it into a Timestamp by itself.
  Map<String, dynamic> toMap() => {
    'title': title,
    'place': place,
    'rules': rules,
    'startTime': startTime,
    'regDeadline': regDeadline,
    'teamLimit': teamLimit,
    'roundCount': roundCount,
    'currentRound': currentRound,
    'status': status.name,
    'registeredTeamIds': registeredTeamIds,
    'scores': scores,
  };

  factory Game.fromMap(String id, Map<String, dynamic> map) {
    final rawScores = map['scores'] as Map? ?? const {};
    return Game(
      id: id,
      title: map['title'] as String? ?? '',
      place: map['place'] as String? ?? '',
      rules: map['rules'] as String? ?? '',
      startTime: _readDate(map['startTime']),
      regDeadline: _readDate(map['regDeadline']),
      teamLimit: (map['teamLimit'] as num?)?.toInt() ?? 0,
      roundCount: (map['roundCount'] as num?)?.toInt() ?? 0,
      currentRound: (map['currentRound'] as num?)?.toInt() ?? 0,
      status: enumFromName(GameStatus.values, map['status']),
      registeredTeamIds: List<String>.from(
        map['registeredTeamIds'] as List? ?? const [],
      ),
      scores: {
        for (final entry in rawScores.entries)
          entry.key as String: [
            for (final p in entry.value as List) (p as num).toInt(),
          ],
      },
    );
  }

  @override
  String toString() => 'Game($id, $title, ${status.name})';
}

// Firestore gives back a Timestamp. Calling toDate() dynamically means
// models don't need cloud_firestore as a dependency.
DateTime _readDate(Object? value) {
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.parse(value);
  if (value != null) return (value as dynamic).toDate() as DateTime;
  return DateTime.fromMillisecondsSinceEpoch(0);
}
