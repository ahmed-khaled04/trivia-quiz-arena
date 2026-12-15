import '../models/challenge.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../repositories/challenge_repository.dart';
import 'mock_data.dart';
import 'mock_delay.dart';

/// In-memory [ChallengeRepository]; sent challenges and their question sets
/// persist for the session.
class MockChallengeRepository implements ChallengeRepository {
  MockChallengeRepository() {
    // The sample challenges come without questions, so each gets its set
    // once here, like a real challenge stores it when it is sent.
    for (final challenge in [..._sent, ..._received]) {
      _questions[challenge.id] = _pickQuestions(challenge);
    }
  }

  final List<Challenge> _sent = [...MockData.sentChallenges];
  final List<Challenge> _received = [...MockData.receivedChallenges];

  /// The exact question set of each challenge, by challenge id.
  final Map<String, List<Question>> _questions = {};

  @override
  Future<List<Challenge>> getSentChallenges() async {
    await simulateNetworkDelay();
    return List.unmodifiable(_sent);
  }

  @override
  Future<List<Challenge>> getReceivedChallenges() async {
    await simulateNetworkDelay();
    return List.unmodifiable(_received);
  }

  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) async {
    await simulateNetworkDelay();
    return _questions[challengeId] ?? const [];
  }

  @override
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required List<Question> questions,
    required int senderScore,
  }) async {
    if (questions.isEmpty) {
      throw ArgumentError.value(questions, 'questions', 'must not be empty');
    }
    await simulateNetworkDelay();
    final friend = _findPlayer(toNickname);
    final challenge = Challenge(
      id: MockData.newId('c'),
      fromNickname: MockData.currentPlayer.nickname,
      toNickname: friend,
      category: category,
      difficulty: difficulty,
      questionCount: questions.length,
      createdAt: DateTime.now(),
      status: ChallengeStatus.pending,
      senderScore: senderScore,
    );
    // A copy, so later changes to the caller's list cannot change the set.
    _questions[challenge.id] = List.unmodifiable(questions);
    _sent.insert(0, challenge);
    return challenge;
  }

  /// The nickname as the player wrote it, matched without case like the
  /// unique nicknames in MS2. Throws when nobody has it or it is the
  /// sender's own.
  static String _findPlayer(String nickname) {
    final wanted = nickname.trim().toLowerCase();
    if (wanted == MockData.currentPlayer.nickname.toLowerCase()) {
      throw Exception("You can't challenge yourself.");
    }
    for (final entry in MockData.globalLeaderboard) {
      if (entry.nickname.toLowerCase() == wanted) return entry.nickname;
    }
    throw Exception('No player is called "${nickname.trim()}".');
  }

  /// A fixed set for a sample challenge from [MockData.questions]: the
  /// challenge's category, its difficulty first, then the category's other
  /// difficulties, each group in id order.
  static List<Question> _pickQuestions(Challenge challenge) {
    int byId(Question a, Question b) => a.id.compareTo(b.id);
    final pool = MockData.questions.where(
      (q) => q.category == challenge.category,
    );
    final preferred = [
      ...pool.where((q) => q.difficulty == challenge.difficulty),
    ]..sort(byId);
    final others = [...pool.where((q) => q.difficulty != challenge.difficulty)]
      ..sort(byId);

    return List.unmodifiable(
      [...preferred, ...others].take(challenge.questionCount),
    );
  }
}
