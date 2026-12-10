/// Hard-coded games, teams and questions for the coordinator screens.
///
/// Used by the Dashboard and Game Control until Sobirjon's models
/// (`lib/models/`) and providers (`gamesProvider`, `teamsProvider`,
/// `questionsProvider`) are merged. Field names follow docs/PLAN.md §5 so the
/// swap is mostly a change of imports. Delete this file after the swap.
library;

enum SampleStatus { upcoming, live, finished }

class SampleMember {
  const SampleMember(this.name, this.contact);

  final String name;
  final String contact;
}

class SampleTeam {
  const SampleTeam({
    required this.id,
    required this.name,
    required this.members,
  });

  final String id;
  final String name;

  /// The first member is the captain.
  final List<SampleMember> members;

  SampleMember get captain => members.first;
}

class SampleQuestion {
  const SampleQuestion({
    required this.round,
    required this.text,
    required this.answer,
  });

  final int round;
  final String text;
  final String answer;
}

class SampleGame {
  const SampleGame({
    required this.id,
    required this.title,
    required this.place,
    required this.startTime,
    required this.regDeadline,
    required this.teamLimit,
    required this.roundCount,
    required this.status,
    this.currentRound = 0,
    this.registeredTeamIds = const [],
    this.scores = const {},
  });

  final String id;
  final String title;
  final String place;
  final DateTime startTime;
  final DateTime regDeadline;
  final int teamLimit;
  final int roundCount;
  final int currentRound;
  final SampleStatus status;
  final List<String> registeredTeamIds;

  /// teamId → points per round (index 0 is round 1).
  final Map<String, List<int>> scores;

  int get registeredCount => registeredTeamIds.length;
  int get spotsLeft => teamLimit - registeredCount;
  bool get isFull => spotsLeft <= 0;

  int totalFor(String teamId) =>
      (scores[teamId] ?? const []).fold(0, (sum, p) => sum + p);

  /// Team with the highest total, or null before any points are scored.
  String? get leaderId {
    String? best;
    var bestTotal = 0;
    for (final id in registeredTeamIds) {
      final total = totalFor(id);
      if (total > bestTotal) {
        best = id;
        bestTotal = total;
      }
    }
    return best;
  }
}

const sampleTeams = <SampleTeam>[
  SampleTeam(
    id: 't1',
    name: 'Bilimdonlar',
    members: [
      SampleMember('Aziza Karimova', '@aziza_k'),
      SampleMember('Jasur Aliyev', '+998 90 123 45 67'),
      SampleMember('Malika Tursunova', '@malika_t'),
    ],
  ),
  SampleTeam(
    id: 't2',
    name: 'Quiz Wizards',
    members: [
      SampleMember('Bekzod Rahimov', '@bekzod_r'),
      SampleMember('Dilnoza Yusupova', '@dilnoza'),
      SampleMember('Sardor Nazarov', '+998 93 765 43 21'),
      SampleMember('Kamola Ergasheva', '@kamola_e'),
    ],
  ),
  SampleTeam(
    id: 't3',
    name: 'Chaqmoq',
    members: [
      SampleMember('Otabek Saidov', '@otabek_s'),
      SampleMember('Nilufar Hamidova', '@nilufar_h'),
      SampleMember('Rustam Qodirov', '+998 97 111 22 33'),
    ],
  ),
  SampleTeam(
    id: 't4',
    name: 'NUU Owls',
    members: [
      SampleMember('Shahzoda Mirzaeva', '@shahzoda_m'),
      SampleMember('Ulugbek Tojiev', '@ulugbek_t'),
      SampleMember('Madina Sobirova', '@madina_s'),
      SampleMember('Firdavs Olimov', '+998 99 444 55 66'),
      SampleMember('Zarina Abdullaeva', '@zarina_a'),
    ],
  ),
  SampleTeam(
    id: 't5',
    name: 'Eureka',
    members: [
      SampleMember('Timur Xolmatov', '@timur_x'),
      SampleMember('Sevara Ismoilova', '@sevara_i'),
      SampleMember('Doniyor Ahmedov', '+998 91 222 33 44'),
    ],
  ),
  SampleTeam(
    id: 't6',
    name: 'Mantiq',
    members: [
      SampleMember('Gulnora Rasulova', '@gulnora_r'),
      SampleMember('Akmal Murodov', '@akmal_m'),
      SampleMember('Lola Shukurova', '+998 94 555 66 77'),
    ],
  ),
];

final sampleGames = <SampleGame>[
  SampleGame(
    id: 'sample-upcoming-1',
    title: 'Winter Cup: Round of 16',
    place: 'Main hall, B-201',
    startTime: DateTime(2026, 12, 19, 18),
    regDeadline: DateTime(2026, 12, 17, 23, 59),
    teamLimit: 20,
    roundCount: 3,
    status: SampleStatus.upcoming,
    registeredTeamIds: const ['t1', 't2', 't3', 't4', 't5', 't6'],
  ),
  SampleGame(
    id: 'sample-upcoming-2',
    title: 'Freshers Quiz Night',
    place: 'Library, 3rd floor',
    startTime: DateTime(2026, 12, 26, 17, 30),
    regDeadline: DateTime(2026, 12, 24, 23, 59),
    teamLimit: 6,
    roundCount: 4,
    status: SampleStatus.upcoming,
    registeredTeamIds: const ['t1', 't2', 't3', 't4', 't5', 't6'],
  ),
  SampleGame(
    id: 'sample-live',
    title: 'NUU Zakovat Cup: Autumn Final',
    place: 'Main hall, B-201',
    startTime: DateTime(2026, 12, 10, 18, 5),
    regDeadline: DateTime(2026, 12, 8, 23, 59),
    teamLimit: 20,
    roundCount: 3,
    currentRound: 2,
    status: SampleStatus.live,
    registeredTeamIds: const ['t1', 't2', 't3', 't4', 't5', 't6'],
    scores: const {
      't1': [4, 5],
      't2': [5, 5],
      't3': [3, 4],
      't4': [4, 3],
      't5': [2, 3],
      't6': [1, 2],
    },
  ),
  SampleGame(
    id: 'sample-finished-1',
    title: 'November Open',
    place: 'Main hall, B-201',
    startTime: DateTime(2026, 11, 5, 18),
    regDeadline: DateTime(2026, 11, 3, 23, 59),
    teamLimit: 20,
    roundCount: 3,
    currentRound: 3,
    status: SampleStatus.finished,
    registeredTeamIds: const ['t1', 't2', 't3', 't4'],
    scores: const {
      't1': [5, 6, 4],
      't2': [4, 4, 5],
      't3': [6, 5, 6],
      't4': [3, 2, 4],
    },
  ),
  SampleGame(
    id: 'sample-finished-2',
    title: 'October Open',
    place: 'Room A-104',
    startTime: DateTime(2026, 10, 22, 18),
    regDeadline: DateTime(2026, 10, 20, 23, 59),
    teamLimit: 20,
    roundCount: 3,
    currentRound: 3,
    status: SampleStatus.finished,
    registeredTeamIds: const ['t2', 't4', 't5', 't6'],
    scores: const {
      't2': [5, 4, 6],
      't4': [4, 4, 3],
      't5': [6, 5, 5],
      't6': [2, 3, 2],
    },
  ),
];

List<SampleQuestion> sampleQuestionsFor(String gameId) =>
    sampleQuestions[gameId] ?? const [];

const sampleQuestions = <String, List<SampleQuestion>>{
  'sample-upcoming-1': [
    SampleQuestion(
      round: 1,
      text: 'Which city was the capital of the Timurid Empire?',
      answer: 'Samarkand',
    ),
    SampleQuestion(
      round: 1,
      text: 'How many bones are in the adult human body?',
      answer: '206',
    ),
    SampleQuestion(
      round: 2,
      text: 'Who wrote "The Canon of Medicine"?',
      answer: '',
    ),
  ],
  'sample-live': [
    SampleQuestion(
      round: 1,
      text: 'Which planet has the shortest day?',
      answer: 'Jupiter',
    ),
    SampleQuestion(
      round: 1,
      text: 'What is the only letter not in the periodic table?',
      answer: 'J',
    ),
    SampleQuestion(
      round: 2,
      text: 'Which scholar from Khorezm gave his name to "algorithm"?',
      answer: 'Al-Khwarizmi',
    ),
    SampleQuestion(
      round: 3,
      text: 'Which sea dried up mostly in the 20th century?',
      answer: 'The Aral Sea',
    ),
  ],
  'sample-finished-1': [
    SampleQuestion(
      round: 1,
      text: 'What is the hardest natural substance?',
      answer: 'Diamond',
    ),
  ],
};

SampleGame? sampleGameById(String id) {
  for (final game in sampleGames) {
    if (game.id == id) return game;
  }
  return null;
}

SampleTeam? sampleTeamById(String id) {
  for (final team in sampleTeams) {
    if (team.id == id) return team;
  }
  return null;
}
