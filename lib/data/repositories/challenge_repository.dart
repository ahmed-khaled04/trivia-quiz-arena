import '../models/challenge.dart';
import '../models/difficulty.dart';

/// Manages friend challenges.
abstract interface class ChallengeRepository {
  Future<List<Challenge>> getSentChallenges();

  Future<List<Challenge>> getReceivedChallenges();

  /// Sends a challenge to [toNickname] using the sender's finished score.
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required int questionCount,
    required int senderScore,
  });
}
