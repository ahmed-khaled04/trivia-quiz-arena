import '../models/answer_record.dart';
import '../models/app_notification.dart';
import '../models/category.dart';
import '../models/category_accuracy.dart';
import '../models/challenge.dart';
import '../models/difficulty.dart';
import '../models/game_mode.dart';
import '../models/leaderboard_entry.dart';
import '../models/match_result.dart';
import '../models/player.dart';
import '../models/question.dart';
import '../models/question_pack.dart';
import 'mock_question_bank.dart';

/// Static sample content for MS1. Everything here is local and fictional
/// apart from the Open Trivia DB category ids.
abstract final class MockData {
  static int _idCounter = 0;

  /// Generates a unique-enough id for in-memory records (no `uuid` package).
  static String newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${(_idCounter++).toRadixString(36)}';

  /// The signed-in sample player.
  static const currentPlayer = Player(
    id: 'p_current',
    nickname: 'QuizNinja',
    totalScore: 18450,
    gamesPlayed: 42,
    correctAnswers: 286,
    totalAnswers: 400,
    currentStreakDays: 5,
    bestStreakDays: 12,
  );

  /// Categories using the real Open Trivia DB ids.
  static const categories = <Category>[
    Category(id: 9, name: 'General Knowledge'),
    Category(id: 11, name: 'Entertainment: Film'),
    Category(id: 12, name: 'Entertainment: Music'),
    Category(id: 15, name: 'Entertainment: Video Games'),
    Category(id: 17, name: 'Science & Nature'),
    Category(id: 18, name: 'Science: Computers'),
    Category(id: 19, name: 'Science: Mathematics'),
    Category(id: 21, name: 'Sports'),
    Category(id: 22, name: 'Geography'),
    Category(id: 23, name: 'History'),
    Category(id: 25, name: 'Art'),
    Category(id: 27, name: 'Animals'),
  ];

  static Question _q(
    int n,
    String category,
    Difficulty difficulty,
    String text,
    String correct,
    List<String> wrong,
  ) => Question(
    id: 'q$n',
    category: category,
    difficulty: difficulty,
    text: text,
    correctAnswer: correct,
    incorrectAnswers: wrong,
  );

  static const _easy = Difficulty.easy;
  static const _med = Difficulty.medium;
  static const _hard = Difficulty.hard;

  /// 144 questions: every one of the 12 categories has at least 12, with at
  /// least 3 of each difficulty. The base list is extended by
  /// [mockExtraQuestions].
  static final List<Question> questions = [
    ...mockExtraQuestions,
    _q(
      1,
      'General Knowledge',
      _easy,
      'How many days are in a leap year?',
      '366',
      ['365', '364', '367'],
    ),
    _q(
      2,
      'General Knowledge',
      _med,
      'Which colour does NOT appear in the Olympic rings?',
      'Purple',
      ['Red', 'Green', 'Black'],
    ),
    _q(
      3,
      'General Knowledge',
      _hard,
      'How many keys does a standard modern piano have?',
      '88',
      ['76', '82', '92'],
    ),
    _q(
      4,
      'Entertainment: Film',
      _easy,
      'Who directed the film "Jaws"?',
      'Steven Spielberg',
      ['George Lucas', 'Ridley Scott', 'James Cameron'],
    ),
    _q(
      5,
      'Entertainment: Film',
      _med,
      'Which film won Best Picture at the 92nd Academy Awards (2020 ceremony)?',
      'Parasite',
      ['1917', 'Joker', 'Ford v Ferrari'],
    ),
    _q(
      6,
      'Entertainment: Film',
      _hard,
      'Who directed "2001: A Space Odyssey"?',
      'Stanley Kubrick',
      ['Ridley Scott', 'Steven Spielberg', 'Andrei Tarkovsky'],
    ),
    _q(
      7,
      'Entertainment: Music',
      _easy,
      'How many strings does a standard guitar have?',
      'Six',
      ['Four', 'Five', 'Seven'],
    ),
    _q(
      8,
      'Entertainment: Music',
      _med,
      'Which composer wrote "The Four Seasons"?',
      'Antonio Vivaldi',
      ['Johann Sebastian Bach', 'Wolfgang Amadeus Mozart', 'George Handel'],
    ),
    _q(
      9,
      'Entertainment: Video Games',
      _easy,
      'What is the name of Mario\'s brother?',
      'Luigi',
      ['Wario', 'Toad', 'Yoshi'],
    ),
    _q(
      10,
      'Entertainment: Video Games',
      _med,
      'In Minecraft, which hostile mob explodes when it gets near you?',
      'Creeper',
      ['Zombie', 'Skeleton', 'Enderman'],
    ),
    _q(
      11,
      'Entertainment: Video Games',
      _hard,
      'In what year was the original arcade Pac-Man released?',
      '1980',
      ['1978', '1982', '1984'],
    ),
    _q(
      12,
      'Science & Nature',
      _easy,
      'Which gas do plants absorb for photosynthesis?',
      'Carbon dioxide',
      ['Oxygen', 'Nitrogen', 'Hydrogen'],
    ),
    _q(
      13,
      'Science & Nature',
      _easy,
      'What is the chemical symbol for gold?',
      'Au',
      ['Ag', 'Gd', 'Go'],
    ),
    _q(
      14,
      'Science & Nature',
      _med,
      'Which part of the human eye controls how much light enters it?',
      'Iris',
      ['Cornea', 'Retina', 'Lens'],
    ),
    _q(
      15,
      'Science & Nature',
      _hard,
      'What is the SI unit of electrical capacitance?',
      'Farad',
      ['Henry', 'Ohm', 'Weber'],
    ),
    _q(
      16,
      'Science: Computers',
      _easy,
      'What does CPU stand for?',
      'Central Processing Unit',
      [
        'Central Program Utility',
        'Computer Personal Unit',
        'Core Processing Update',
      ],
    ),
    _q(
      17,
      'Science: Computers',
      _med,
      'Which programming language was created by Guido van Rossum?',
      'Python',
      ['Ruby', 'Perl', 'Java'],
    ),
    _q(
      18,
      'Science: Computers',
      _med,
      'What does HTTP stand for?',
      'HyperText Transfer Protocol',
      [
        'HyperText Transmission Process',
        'High Transfer Text Protocol',
        'Hyperlink Transfer Text Program',
      ],
    ),
    _q(
      19,
      'Science: Computers',
      _hard,
      'What is the decimal value of the binary number 101101?',
      '45',
      ['43', '41', '47'],
    ),
    _q(
      20,
      'Science: Computers',
      _hard,
      'Which sorting algorithm is O(n log n) on average but O(n^2) in its '
          'worst case?',
      'Quick Sort',
      ['Merge Sort', 'Heap Sort', 'Counting Sort'],
    ),
    _q(21, 'Science: Mathematics', _easy, 'What is 7 x 8?', '56', [
      '54',
      '48',
      '63',
    ]),
    _q(
      22,
      'Science: Mathematics',
      _med,
      'What is the derivative of x squared with respect to x?',
      '2x',
      ['x', 'x^2', '2'],
    ),
    _q(
      23,
      'Science: Mathematics',
      _hard,
      'What is the sum of the interior angles of a hexagon?',
      '720 degrees',
      ['540 degrees', '900 degrees', '360 degrees'],
    ),
    _q(
      24,
      'Sports',
      _easy,
      'How many players from one team are on the pitch in a football '
          '(soccer) match?',
      '11',
      ['9', '10', '12'],
    ),
    _q(
      25,
      'Sports',
      _med,
      'Which country won the 2018 FIFA World Cup?',
      'France',
      ['Croatia', 'Brazil', 'Germany'],
    ),
    _q(26, 'Sports', _med, 'How long is an official marathon?', '42.195 km', [
      '40 km',
      '50 km',
      '36.195 km',
    ]),
    _q(
      27,
      'Sports',
      _hard,
      'Which city hosted the 1992 Summer Olympics?',
      'Barcelona',
      ['Atlanta', 'Seoul', 'Sydney'],
    ),
    _q(28, 'Geography', _easy, 'What is the capital of Japan?', 'Tokyo', [
      'Kyoto',
      'Osaka',
      'Seoul',
    ]),
    _q(
      29,
      'Geography',
      _easy,
      'Which is the largest ocean on Earth?',
      'Pacific Ocean',
      ['Atlantic Ocean', 'Indian Ocean', 'Arctic Ocean'],
    ),
    _q(30, 'Geography', _med, 'What is the capital of Australia?', 'Canberra', [
      'Sydney',
      'Melbourne',
      'Perth',
    ]),
    _q(
      31,
      'Geography',
      _hard,
      'Which country has the most time zones, counting overseas '
          'territories?',
      'France',
      ['Russia', 'United States', 'China'],
    ),
    _q(
      32,
      'History',
      _easy,
      'Who was the first President of the United '
          'States?',
      'George Washington',
      ['Thomas Jefferson', 'Abraham Lincoln', 'John Adams'],
    ),
    _q(33, 'History', _med, 'In which year did the Berlin Wall fall?', '1989', [
      '1991',
      '1987',
      '1985',
    ]),
    _q(34, 'History', _hard, 'Who was the first emperor of Rome?', 'Augustus', [
      'Julius Caesar',
      'Nero',
      'Trajan',
    ]),
    _q(
      35,
      'History',
      _hard,
      'The Peace of Westphalia in 1648 ended which conflict?',
      'The Thirty Years\' War',
      [
        'The Hundred Years\' War',
        'The Seven Years\' War',
        'The Wars of the Roses',
      ],
    ),
    _q(36, 'Art', _easy, 'Who painted the Mona Lisa?', 'Leonardo da Vinci', [
      'Michelangelo',
      'Raphael',
      'Donatello',
    ]),
    _q(
      37,
      'Art',
      _med,
      'Which artist painted "The Starry Night"?',
      'Vincent van Gogh',
      ['Claude Monet', 'Paul Cezanne', 'Edvard Munch'],
    ),
    _q(
      38,
      'Art',
      _hard,
      'Who painted "The Garden of Earthly Delights"?',
      'Hieronymus Bosch',
      ['Pieter Bruegel the Elder', 'Jan van Eyck', 'Albrecht Durer'],
    ),
    _q(
      39,
      'Animals',
      _easy,
      'What is the largest mammal on Earth?',
      'Blue whale',
      ['African elephant', 'Giraffe', 'Orca'],
    ),
    _q(40, 'Animals', _med, 'How many hearts does an octopus have?', 'Three', [
      'One',
      'Two',
      'Four',
    ]),
    _q(41, 'Animals', _hard, 'What is a group of crows called?', 'A murder', [
      'A parliament',
      'A pride',
      'A shiver',
    ]),
  ];

  static const _leaderNames = [
    'PixelPirate',
    'TriviaQueen',
    'BrainStorm',
    'QuizNinja',
    'NerdAlert',
    'FactHunter',
    'MindMaze',
    'Trivialist',
    'WiseOwl',
    'LuckyGuess',
  ];

  static List<LeaderboardEntry> _board(List<int> scores) => [
    for (var i = 0; i < _leaderNames.length; i++)
      LeaderboardEntry(
        rank: i + 1,
        playerId: _leaderNames[i] == currentPlayer.nickname
            ? currentPlayer.id
            : 'p_${_leaderNames[i].toLowerCase()}',
        nickname: _leaderNames[i],
        score: scores[i],
        isCurrentPlayer: _leaderNames[i] == currentPlayer.nickname,
      ),
  ];

  static final List<LeaderboardEntry> globalLeaderboard = _board([
    48200,
    45150,
    41900,
    18450,
    17800,
    16250,
    15100,
    13900,
    12400,
    11050,
  ]);

  static final List<LeaderboardEntry> weeklyLeaderboard = _board([
    3150,
    2900,
    2750,
    2600,
    2380,
    2100,
    1950,
    1700,
    1420,
    980,
  ]);

  static DateTime _daysAgo(int days, [int hour = 18]) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - days, hour);
  }

  static final List<Challenge> sentChallenges = [
    Challenge(
      id: 'c1',
      fromNickname: currentPlayer.nickname,
      toNickname: 'TriviaQueen',
      category: 'Science & Nature',
      difficulty: Difficulty.medium,
      questionCount: 10,
      createdAt: _daysAgo(1),
      status: ChallengeStatus.pending,
      senderScore: 820,
    ),
    Challenge(
      id: 'c2',
      fromNickname: currentPlayer.nickname,
      toNickname: 'BrainStorm',
      category: 'History',
      difficulty: Difficulty.hard,
      questionCount: 10,
      createdAt: _daysAgo(4),
      status: ChallengeStatus.completed,
      senderScore: 910,
      receiverScore: 740,
    ),
    Challenge(
      id: 'c3',
      fromNickname: currentPlayer.nickname,
      toNickname: 'WiseOwl',
      category: 'Sports',
      difficulty: Difficulty.easy,
      questionCount: 5,
      createdAt: _daysAgo(12),
      status: ChallengeStatus.expired,
      senderScore: 560,
    ),
  ];

  static final List<Challenge> receivedChallenges = [
    Challenge(
      id: 'c4',
      fromNickname: 'PixelPirate',
      toNickname: currentPlayer.nickname,
      category: 'Entertainment: Video Games',
      difficulty: Difficulty.medium,
      questionCount: 10,
      createdAt: _daysAgo(0, 9),
      status: ChallengeStatus.pending,
      senderScore: 870,
      direction: ChallengeDirection.received,
    ),
    Challenge(
      id: 'c5',
      fromNickname: 'NerdAlert',
      toNickname: currentPlayer.nickname,
      category: 'Science: Computers',
      difficulty: Difficulty.hard,
      questionCount: 8,
      createdAt: _daysAgo(3),
      status: ChallengeStatus.completed,
      senderScore: 650,
      receiverScore: 700,
      direction: ChallengeDirection.received,
    ),
    Challenge(
      id: 'c6',
      fromNickname: 'LuckyGuess',
      toNickname: currentPlayer.nickname,
      category: 'Geography',
      difficulty: Difficulty.easy,
      questionCount: 5,
      createdAt: _daysAgo(15),
      status: ChallengeStatus.expired,
      senderScore: 430,
      direction: ChallengeDirection.received,
    ),
  ];

  static final List<AppNotification> notifications = [
    AppNotification(
      id: 'notice-challenge-c4',
      type: AppNotificationType.friendChallengeReceived,
      title: 'New friend challenge',
      body: 'PixelPirate challenged you to a Video Games quiz.',
      timestamp: DateTime.now().subtract(const Duration(minutes: 12)),
    ),
    AppNotification(
      id: 'notice-result-c5',
      type: AppNotificationType.challengeResultReady,
      title: 'Challenge result ready',
      body: 'The final scores from your challenge with NerdAlert are ready.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    AppNotification(
      id: 'notice-daily-challenge',
      type: AppNotificationType.dailyChallengeReminder,
      title: 'Daily challenge reminder',
      body: 'Today’s Science & Nature quiz is ready to play.',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      isRead: true,
    ),
    AppNotification(
      id: 'notice-streak',
      type: AppNotificationType.streakReminder,
      title: 'Streak reminder',
      body: 'Play the daily challenge to keep your streak going.',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      isRead: true,
    ),
  ];

  static PackQuestion _pq(
    int n,
    String text,
    List<String> options,
    int correctIndex,
  ) => PackQuestion(
    id: 'pq$n',
    text: text,
    options: options,
    correctIndex: correctIndex,
  );

  static final List<QuestionPack> myPacks = [
    QuestionPack(
      id: 'pack1',
      title: 'CSE 431 Midterm Review',
      description: 'Flutter and mobile development basics.',
      authorName: currentPlayer.nickname,
      isShared: true,
      updatedAt: _daysAgo(2),
      questions: [
        _pq(1, 'Which language is used to write Flutter apps?', [
          'Dart',
          'Kotlin',
          'Swift',
          'Java',
        ], 0),
        _pq(2, 'What is the basic building block of a Flutter UI?', [
          'Widget',
          'Fragment',
          'Activity',
          'Component',
        ], 0),
        _pq(3, 'Which widget rebuilds when its State calls setState?', [
          'StatefulWidget',
          'StatelessWidget',
          'InheritedWidget',
          'Container',
        ], 0),
        _pq(
          4,
          'Which package is commonly used for state management with '
          'ChangeNotifier?',
          ['provider', 'dio', 'sqflite', 'fl_chart'],
          0,
        ),
        _pq(5, 'In MVVM, which layer talks to repositories?', [
          'View-model',
          'View',
          'Widget',
          'Theme',
        ], 0),
      ],
    ),
    QuestionPack(
      id: 'pack2',
      title: 'Cairo Landmarks',
      description: 'How well do you know Egypt\'s capital?',
      authorName: currentPlayer.nickname,
      updatedAt: _daysAgo(9),
      questions: [
        _pq(6, 'Which river runs through Cairo?', [
          'Tigris',
          'Nile',
          'Euphrates',
          'Danube',
        ], 1),
        _pq(7, 'Which pyramid is the largest at Giza?', [
          'Khufu',
          'Khafre',
          'Menkaure',
          'Djoser',
        ], 0),
        _pq(8, 'What is the name of the famous Cairo bazaar?', [
          'Khan el-Khalili',
          'Grand Bazaar',
          'Souk Waqif',
          'Jemaa el-Fnaa',
        ], 0),
        _pq(9, 'Which ancient statue sits near the Giza pyramids?', [
          'The Sphinx',
          'Colossus of Rhodes',
          'Moai',
          'Christ the '
              'Redeemer',
        ], 0),
        _pq(10, 'Cairo is the capital of which country?', [
          'Morocco',
          'Jordan',
          'Egypt',
          'Sudan',
        ], 2),
      ],
    ),
  ];

  static final List<QuestionPack> sharedPacks = [
    QuestionPack(
      id: 'pack3',
      title: 'Space Oddities',
      description: 'Planets, stars and space missions.',
      authorName: 'WiseOwl',
      isShared: true,
      updatedAt: _daysAgo(5),
      questions: [
        _pq(11, 'Which planet is known as the Red Planet?', [
          'Venus',
          'Mars',
          'Jupiter',
          'Mercury',
        ], 1),
        _pq(12, 'Who was the first human in space?', [
          'Neil Armstrong',
          'Yuri Gagarin',
          'Buzz Aldrin',
          'Alan Shepard',
        ], 1),
        _pq(13, 'Which is the largest planet in the Solar System?', [
          'Saturn',
          'Neptune',
          'Jupiter',
          'Uranus',
        ], 2),
        _pq(14, 'What is the name of our galaxy?', [
          'Andromeda',
          'Milky Way',
          'Triangulum',
          'Whirlpool',
        ], 1),
        _pq(15, 'In which year did Apollo 11 land on the Moon?', [
          '1965',
          '1969',
          '1972',
          '1975',
        ], 1),
        _pq(16, 'Which planet has the most prominent ring system?', [
          'Saturn',
          'Mars',
          'Earth',
          'Mercury',
        ], 0),
      ],
    ),
    QuestionPack(
      id: 'pack4',
      title: 'Football Legends',
      description: 'Famous players and iconic matches.',
      authorName: 'PixelPirate',
      isShared: true,
      updatedAt: _daysAgo(8),
      questions: [
        _pq(17, 'Which country has won the most men\'s World Cups?', [
          'Germany',
          'Italy',
          'Brazil',
          'Argentina',
        ], 2),
        _pq(18, 'Which player is nicknamed "La Pulga"?', [
          'Lionel Messi',
          'Neymar',
          'Andres Iniesta',
          'Xavi',
        ], 0),
        _pq(19, 'How long is a standard football match without extra time?', [
          '80 minutes',
          '90 minutes',
          '100 minutes',
          '120 minutes',
        ], 1),
        _pq(20, 'Which Egyptian forward played for Liverpool from 2017?', [
          'Mohamed Salah',
          'Mohamed Elneny',
          'Trezeguet',
          'Amr Zaki',
        ], 0),
        _pq(21, 'What colour card sends a player off the pitch?', [
          'Yellow',
          'Red',
          'Green',
          'Blue',
        ], 1),
      ],
    ),
  ];

  /// Builds answer records for [qs]. A pick of null means timed out; otherwise
  /// the index into [Question.options]. Points: 100 plus a time bonus.
  static List<AnswerRecord> _answers(List<Question> qs, List<int?> picks) => [
    for (var i = 0; i < qs.length; i++)
      () {
        final pick = picks[i];
        final chosen = pick == null ? null : qs[i].options[pick];
        final correct = chosen == qs[i].correctAnswer;
        final seconds = pick == null ? 15 : 3 + (i * 2) % 9;
        return AnswerRecord(
          question: qs[i],
          chosenAnswer: chosen,
          isCorrect: correct,
          timeTaken: Duration(seconds: seconds),
          pointsEarned: correct ? 100 + (15 - seconds) * 5 : 0,
        );
      }(),
  ];

  /// Converts a pack's questions so a custom-pack match can reference them.
  static List<Question> _packAsQuestions(QuestionPack pack) => [
    for (final q in pack.questions)
      Question(
        id: q.id,
        category: pack.title,
        difficulty: Difficulty.medium,
        text: q.text,
        correctAnswer: q.correctAnswer,
        incorrectAnswers: [
          for (var i = 0; i < q.options.length; i++)
            if (i != q.correctIndex) q.options[i],
        ],
      ),
  ];

  static List<Question> _byCategory(String name, [int max = 4]) =>
      questions.where((q) => q.category == name).take(max).toList();

  /// Picks that answer correctly except at the given wrong indexes.
  static List<int?> _picks(
    List<Question> qs, {
    Set<int> wrong = const {},
    Set<int> skipped = const {},
  }) {
    return [
      for (var i = 0; i < qs.length; i++)
        if (skipped.contains(i))
          null
        else if (wrong.contains(i))
          (qs[i].options.indexOf(qs[i].correctAnswer) + 1) % 4
        else
          qs[i].options.indexOf(qs[i].correctAnswer),
    ];
  }

  static MatchResult _match(
    String id,
    GameMode mode,
    String category,
    Difficulty difficulty,
    DateTime playedAt,
    List<Question> qs, {
    Set<int> wrong = const {},
    Set<int> skipped = const {},
    List<PlayerScore> playerScores = const [],
  }) {
    final answers = _answers(qs, _picks(qs, wrong: wrong, skipped: skipped));
    return MatchResult(
      id: id,
      mode: mode,
      category: category,
      difficulty: difficulty,
      playedAt: playedAt,
      totalScore: answers.fold(0, (sum, a) => sum + a.pointsEarned),
      answers: answers,
      playerScores: playerScores,
    );
  }

  /// Past matches, newest first.
  static final List<MatchResult> matchHistory = [
    _match(
      'm1',
      GameMode.solo,
      'Science: Computers',
      Difficulty.hard,
      _daysAgo(0, 8),
      _byCategory('Science: Computers', 5),
      wrong: {2},
    ),
    _match(
      'm2',
      GameMode.passAndPlay,
      'History',
      Difficulty.hard,
      _daysAgo(1),
      _byCategory('History'),
      wrong: {1},
      playerScores: const [
        PlayerScore(name: 'QuizNinja', score: 430),
        PlayerScore(name: 'Sara', score: 310),
        PlayerScore(name: 'Omar', score: 240),
      ],
    ),
    _match(
      'm3',
      GameMode.challenge,
      'Science & Nature',
      Difficulty.medium,
      _daysAgo(3),
      _byCategory('Science & Nature'),
      skipped: {3},
    ),
    _match(
      'm4',
      GameMode.solo,
      'Geography',
      Difficulty.easy,
      _daysAgo(5),
      _byCategory('Geography'),
      wrong: {2},
    ),
    _match(
      'm5',
      GameMode.customPack,
      'CSE 431 Midterm Review',
      Difficulty.medium,
      _daysAgo(7),
      _packAsQuestions(myPacks.first),
      wrong: {0, 3},
    ),
    _match(
      'm6',
      GameMode.solo,
      'Animals',
      Difficulty.easy,
      _daysAgo(10),
      _byCategory('Animals'),
      wrong: {1, 2},
    ),
  ];

  static const categoryAccuracy = <CategoryAccuracy>[
    CategoryAccuracy(categoryName: 'Science & Nature', correct: 52, total: 64),
    CategoryAccuracy(
      categoryName: 'Science: Computers',
      correct: 48,
      total: 60,
    ),
    CategoryAccuracy(categoryName: 'Geography', correct: 40, total: 55),
    CategoryAccuracy(categoryName: 'History', correct: 30, total: 50),
    CategoryAccuracy(categoryName: 'Sports', correct: 28, total: 45),
    CategoryAccuracy(
      categoryName: 'Entertainment: Film',
      correct: 33,
      total: 40,
    ),
    CategoryAccuracy(categoryName: 'Animals', correct: 25, total: 30),
    CategoryAccuracy(categoryName: 'Art', correct: 12, total: 20),
  ];
}
