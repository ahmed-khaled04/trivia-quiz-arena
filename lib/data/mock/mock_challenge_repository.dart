import '../models/challenge.dart';
import '../models/difficulty.dart';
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
