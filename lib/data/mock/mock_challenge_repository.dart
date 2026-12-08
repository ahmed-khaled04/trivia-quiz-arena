import '../models/challenge.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../repositories/challenge_repository.dart';
import 'mock_data.dart';
import 'mock_delay.dart';

/// In-memory [ChallengeRepository]; sent challenges persist for the session.
class MockChallengeRepository implements ChallengeRepository {
  final List<Challenge> _sent = [...MockData.sentChallenges];
  final List<Challenge> _received = [...MockData.receivedChallenges];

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

  /// Mock challenges keep no question list, so the set is picked from
  /// [MockData.questions] the same way every time: the challenge's category,
  /// its difficulty first, then the category's other difficulties, each
  /// group in id order.
  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) async {
    await simulateNetworkDelay();
    final matches = [..._sent, ..._received].where((c) => c.id == challengeId);
    if (matches.isEmpty) return const [];
    final challenge = matches.first;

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

  @override
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required int questionCount,
    required int senderScore,
  }) async {
    await simulateNetworkDelay();
    final challenge = Challenge(
      id: MockData.newId('c'),
      fromNickname: MockData.currentPlayer.nickname,
      toNickname: toNickname,
      category: category,
      difficulty: difficulty,
      questionCount: questionCount,
      createdAt: DateTime.now(),
      status: ChallengeStatus.pending,
      senderScore: senderScore,
    );
    _sent.insert(0, challenge);
    return challenge;
  }
}
