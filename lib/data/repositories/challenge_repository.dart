import '../models/challenge.dart';
import '../models/difficulty.dart';
import '../models/question.dart';

/// Manages friend challenges.
abstract interface class ChallengeRepository {
  Future<List<Challenge>> getSentChallenges();

  Future<List<Challenge>> getReceivedChallenges();

  /// The questions of challenge [challengeId], in order: the same set for
  /// both players. Empty if the challenge is unknown.
  Future<List<Question>> getChallengeQuestions(String challengeId);

  /// Sends a challenge to [toNickname] using the sender's finished score.
  ///
  /// [questions] is the exact set the sender played, in order; the friend
  /// gets the same set from [getChallengeQuestions]. The challenge's
  /// question count is its length.
  ///
  /// Throws [ArgumentError] when [questions] is empty, and [Exception] when
  /// no player has [toNickname] or it is the sender's own nickname.
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required List<Question> questions,
    required int senderScore,
  });
}
