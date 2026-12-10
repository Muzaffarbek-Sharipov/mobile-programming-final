import '../../models/models.dart';

/// Demo data for the mock repositories:
/// 2 coordinators, 20 students, 5 teams, 6 games (2 upcoming, 1 live,
/// 3 finished) and 30 questions.
///
/// Every account uses the password [Seed.password]. Handy logins:
///   coordinator  100001
///   captain      240101 (Bilimdonlar)
///   no team      240118
///   invited      240117 (to Mantiq)
///
/// Dates are relative to [now] so upcoming games stay upcoming.
class Seed {
  Seed._(this.users, this.teams, this.games, this.questions);

  static const password = 'zakovat123';

  final List<AppUser> users;
  final List<Team> teams;
  final List<Game> games;
  final List<Question> questions;

  factory Seed.build(DateTime now) {
    DateTime day(int offset, int hour) =>
        DateTime(now.year, now.month, now.day + offset, hour);

    final users = [
      const AppUser(
        id: 'c1',
        name: 'Dilshod Rakhimov',
        faculty: 'Student Affairs',
        studentId: '100001',
        contact: '@dilshod_r',
        role: Role.coordinator,
      ),
      const AppUser(
        id: 'c2',
        name: 'Nodira Saidova',
        faculty: 'Student Affairs',
        studentId: '100002',
        contact: '+998 90 111 22 33',
        role: Role.coordinator,
      ),
      for (final (i, s) in _students.indexed)
        AppUser(
          id: 'u${(i + 1).toString().padLeft(2, '0')}',
          name: s.$1,
          faculty: s.$2,
          studentId: '2401${(i + 1).toString().padLeft(2, '0')}',
          contact: s.$3,
          teamId: _teamOf(i + 1),
        ),
    ];

    const teams = [
      Team(
        id: 't1',
        name: 'Bilimdonlar',
        captainId: 'u01',
        memberIds: ['u01', 'u02', 'u03', 'u04'],
      ),
      Team(
        id: 't2',
        name: 'Quiz Wizards',
        captainId: 'u05',
        memberIds: ['u05', 'u06', 'u07', 'u08'],
      ),
      Team(
        id: 't3',
        name: 'Chaqmoq',
        captainId: 'u09',
        memberIds: ['u09', 'u10', 'u11'],
      ),
      Team(
        id: 't4',
        name: 'NUU Owls',
        captainId: 'u12',
        memberIds: ['u12', 'u13', 'u14'],
      ),
      Team(
        id: 't5',
        name: 'Mantiq',
        captainId: 'u15',
        memberIds: ['u15', 'u16'],
        invitedIds: ['u17'],
      ),
    ];

    final games = [
      Game(
        id: 'g1',
        title: 'Weekly Zakovat #7',
        place: 'Main hall, room 101',
        rules: 'Teams of 2 to 6. One minute per question. No phones.',
        startTime: day(5, 16),
        regDeadline: day(4, 23),
        teamLimit: 12,
        roundCount: 3,
        registeredTeamIds: const ['t1', 't2', 't3'],
      ),
      Game(
        id: 'g2',
        title: 'Freshers Cup',
        place: 'Library, 2nd floor',
        rules: 'Only 4 teams this time, first come first served.',
        startTime: day(12, 15),
        regDeadline: day(10, 23),
        teamLimit: 4,
        roundCount: 3,
        registeredTeamIds: const ['t1', 't2', 't3', 't4'],
      ),
      Game(
        id: 'g3',
        title: 'NUU Zakovat Cup: Autumn Final',
        place: 'Main hall, room 101',
        rules: 'Three rounds, the best team wins the cup.',
        startTime: now.subtract(const Duration(hours: 1)),
        regDeadline: day(-2, 23),
        teamLimit: 10,
        roundCount: 3,
        currentRound: 2,
        status: GameStatus.live,
        registeredTeamIds: const ['t1', 't2', 't3', 't4', 't5'],
        scores: const {
          't1': [4, 2],
          't2': [5, 3],
          't3': [3, 1],
          't4': [4, 0],
          't5': [2, 1],
        },
      ),
      Game(
        id: 'g4',
        title: 'Weekly Zakovat #6',
        place: 'Main hall, room 101',
        startTime: day(-7, 16),
        regDeadline: day(-8, 23),
        teamLimit: 12,
        roundCount: 3,
        currentRound: 3,
        status: GameStatus.finished,
        registeredTeamIds: const ['t1', 't2', 't3', 't4'],
        scores: const {
          't1': [3, 4, 2],
          't2': [4, 2, 3],
          't3': [2, 2, 1],
          't4': [3, 1, 3],
        },
      ),
      Game(
        id: 'g5',
        title: 'Weekly Zakovat #5',
        place: 'Room 204',
        startTime: day(-14, 16),
        regDeadline: day(-15, 23),
        teamLimit: 12,
        roundCount: 3,
        currentRound: 3,
        status: GameStatus.finished,
        registeredTeamIds: const ['t1', 't2', 't3', 't4', 't5'],
        scores: const {
          't1': [2, 3, 3],
          't2': [3, 3, 4],
          't3': [4, 2, 2],
          't4': [1, 2, 2],
          't5': [2, 1, 3],
        },
      ),
      Game(
        id: 'g6',
        title: 'Faculty Friendly',
        place: 'Room 204',
        startTime: day(-21, 17),
        regDeadline: day(-22, 23),
        teamLimit: 6,
        roundCount: 2,
        currentRound: 2,
        status: GameStatus.finished,
        registeredTeamIds: const ['t2', 't3', 't4'],
        scores: const {
          't2': [5, 4],
          't3': [3, 5],
          't4': [2, 3],
        },
      ),
    ];

    // g6 has no questions on purpose, the Dashboard shows that case.
    final questions = [
      for (final (i, q) in _questions.indexed)
        Question(
          id: 'q${(i + 1).toString().padLeft(2, '0')}',
          gameId: q.$1,
          round: q.$2,
          text: q.$3,
          answer: q.$4,
        ),
    ];

    return Seed._(users, teams, games, questions);
  }

  static String? _teamOf(int student) => switch (student) {
    <= 4 => 't1',
    <= 8 => 't2',
    <= 11 => 't3',
    <= 14 => 't4',
    <= 16 => 't5',
    _ => null,
  };

  // name, faculty, contact
  static const _students = [
    ('Aziza Karimova', 'Computer Science', '@aziza_k'),
    ('Jasur Aliyev', 'Computer Science', '+998 90 123 45 67'),
    ('Malika Tursunova', 'Economics', '@malika_t'),
    ('Otabek Yuldashev', 'Software Engineering', '@otabek_y'),
    ('Bekzod Rahimov', 'Software Engineering', '@bekzod_r'),
    ('Dilnoza Yusupova', 'Economics', '@dilnoza'),
    ('Sardor Nazarov', 'Mathematics', '+998 93 765 43 21'),
    ('Kamola Ergasheva', 'Computer Science', '@kamola_e'),
    ('Ulugbek Hasanov', 'Physics', '@ulugbek_h'),
    ('Madina Qodirova', 'Mathematics', '@madina_q'),
    ('Farhod Sobirov', 'Software Engineering', '+998 97 222 33 44'),
    ('Nilufar Abdullayeva', 'Economics', '@nilufar_a'),
    ('Shoxrux Mirzayev', 'Computer Science', '@shoxrux'),
    ('Zarina Islomova', 'Physics', '@zarina_i'),
    ('Javohir Tojiboyev', 'Software Engineering', '@javohir_t'),
    ('Sevara Normatova', 'Mathematics', '+998 91 555 66 77'),
    ('Akmal Rustamov', 'Computer Science', '@akmal_r'),
    ('Gulnora Xolmatova', 'Economics', '@gulnora_x'),
    ('Temur Ismoilov', 'Physics', '@temur_i'),
    ('Laylo Bakirova', 'Software Engineering', '@laylo_b'),
  ];

  // gameId, round, question, answer
  static const _questions = [
    (
      'g1',
      1,
      'Which city was the capital of Amir Temur\'s empire?',
      'Samarkand',
    ),
    ('g1', 1, 'What is the chemical symbol for gold?', 'Au'),
    (
      'g1',
      2,
      'Which planet has the shortest day in the Solar System?',
      'Jupiter',
    ),
    ('g1', 2, 'How many players does a football team have on the field?', '11'),

    ('g3', 1, 'Who wrote "Boburnoma"?', 'Zahiriddin Muhammad Babur'),
    ('g3', 1, 'What is the largest ocean on Earth?', 'The Pacific Ocean'),
    (
      'g3',
      2,
      'Which scholar from Khorezm gave his name to the word "algorithm"?',
      'Al-Khwarizmi',
    ),
    ('g3', 2, 'How many bones are there in an adult human body?', '206'),
    ('g3', 3, 'In which year did Uzbekistan become independent?', '1991'),
    (
      'g3',
      3,
      'Which gas do plants take from the air for photosynthesis?',
      'Carbon dioxide',
    ),

    (
      'g4',
      1,
      'Which ruler and astronomer built an observatory in Samarkand in the 15th century?',
      'Ulugh Beg',
    ),
    (
      'g4',
      1,
      'Which sea between Uzbekistan and Kazakhstan has shrunk dramatically since the 1960s?',
      'The Aral Sea',
    ),
    ('g4', 1, 'What is the smallest prime number?', '2'),
    ('g4', 2, 'Who painted the Mona Lisa?', 'Leonardo da Vinci'),
    ('g4', 2, 'What is the hardest natural material?', 'Diamond'),
    ('g4', 2, 'Who wrote "The Canon of Medicine"?', 'Ibn Sina (Avicenna)'),
    ('g4', 3, 'What is the capital of Japan?', 'Tokyo'),
    (
      'g4',
      3,
      'Which programming language are Flutter apps written in?',
      'Dart',
    ),
    (
      'g4',
      3,
      'At what temperature in Celsius does water boil at sea level?',
      '100',
    ),
    ('g4', 3, 'In which city is the Registan square?', 'Samarkand'),

    (
      'g5',
      1,
      'Which poet is called the founder of Uzbek literature?',
      'Alisher Navoi',
    ),
    ('g5', 1, 'What is the largest planet in the Solar System?', 'Jupiter'),
    ('g5', 1, 'How many continents are there?', '7'),
    ('g5', 2, 'Which element has atomic number 1?', 'Hydrogen'),
    (
      'g5',
      2,
      'Which ancient trade route passed through Samarkand and Bukhara?',
      'The Silk Road',
    ),
    ('g5', 2, 'What is the square root of 144?', '12'),
    ('g5', 3, 'Who came up with the theory of relativity?', 'Albert Einstein'),
    ('g5', 3, 'What is the currency of Uzbekistan?', 'Uzbek som'),
    ('g5', 3, 'Which organ pumps blood through the body?', 'The heart'),
    ('g5', 3, 'How many regions (viloyats) does Uzbekistan have?', '12'),
  ];
}
