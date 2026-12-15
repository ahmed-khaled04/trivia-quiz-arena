import '../models/challenge.dart';

/// A challenge document as the upload transaction reads it.
class StoredChallenge {
  const StoredChallenge({
    required this.toUid,
    required this.status,
    this.receiverScore,
  });

  /// The player the challenge was sent to.
  final String toUid;
  final ChallengeStatus status;

  /// Null until the receiver's first finished attempt is counted.
  final int? receiverScore;
}

/// What is already stored for one score upload, read at the start of the
/// transaction.
class StoredScores {
  const StoredScores({
    this.alreadyUploaded = false,
    this.totalScore = 0,
    this.weeklyBestScore,
    this.challenge,
  });

  /// True when `uploaded_matches/{matchId}` exists: the match was counted.
  final bool alreadyUploaded;

  /// The player's global `totalScore`; 0 when they have no document yet.
  final int totalScore;

  /// The player's `bestScore` this week; null when they have no document
  /// for this week yet.
  final int? weeklyBestScore;

  /// The challenge the match answered; null for a normal match.
  final StoredChallenge? challenge;
}

/// What one score upload writes. A null value leaves that document as it is.
class ScoreUploadPlan {
  const ScoreUploadPlan({
    this.totalScore,
    this.weeklyBestScore,
    this.challengeReceiverScore,
  }) : alreadyCounted = false;

  const ScoreUploadPlan._skip()
    : alreadyCounted = true,
      totalScore = null,
      weeklyBestScore = null,
      challengeReceiverScore = null;

  /// The plan for a match that was already counted: nothing is written and
  /// the queued row can be deleted.
  static const skip = ScoreUploadPlan._skip();

  /// True when the match was counted before, so nothing is written.
  final bool alreadyCounted;

  /// The new global `totalScore`.
  final int? totalScore;

  /// The new weekly `bestScore`; null when the stored best is not beaten.
  final int? weeklyBestScore;

  /// The `receiverScore` to save, with the status set to completed; null
  /// when the challenge must not change.
  final int? challengeReceiverScore;

  /// Whether `uploaded_matches/{matchId}` is written, so a retry of the same
  /// match is skipped.
  bool get marksUploaded => !alreadyCounted;

  @override
  bool operator ==(Object other) =>
      other is ScoreUploadPlan &&
      other.alreadyCounted == alreadyCounted &&
      other.totalScore == totalScore &&
      other.weeklyBestScore == weeklyBestScore &&
      other.challengeReceiverScore == challengeReceiverScore;

  @override
  int get hashCode => Object.hash(
    alreadyCounted,
    totalScore,
    weeklyBestScore,
    challengeReceiverScore,
  );

  @override
  String toString() =>
      'ScoreUploadPlan(alreadyCounted: $alreadyCounted, '
      'totalScore: $totalScore, weeklyBestScore: $weeklyBestScore, '
      'challengeReceiverScore: $challengeReceiverScore)';
}

/// The conflict rules of a score upload. The uploader's Firestore
/// transaction reads [StoredScores], calls [plan] and writes the result, so
/// the rules hold even when two uploads race or one is retried.
abstract final class ScoreUploadRules {
  /// What to write when [playerId] uploads a match worth [score].
  ///
  /// - A match that was already uploaded is not counted again.
  /// - The global total grows by [score].
  /// - The weekly board keeps the player's best score, not the latest.
  /// - A challenge takes only the receiver's first finished attempt, and
  ///   only while it is still pending.
  ///
  /// Throws [ArgumentError] when [score] is negative.
  static ScoreUploadPlan plan({
    required String playerId,
    required int score,
    required StoredScores stored,
  }) {
    if (score < 0) {
      throw ArgumentError.value(score, 'score', 'must not be negative');
    }
    if (stored.alreadyUploaded) return ScoreUploadPlan.skip;

    final best = stored.weeklyBestScore;
    return ScoreUploadPlan(
      totalScore: stored.totalScore + score,
      weeklyBestScore: best == null || score > best ? score : null,
      challengeReceiverScore: _countsForChallenge(playerId, stored.challenge)
          ? score
          : null,
    );
  }

  static bool _countsForChallenge(
    String playerId,
    StoredChallenge? challenge,
  ) =>
      challenge != null &&
      challenge.toUid == playerId &&
      challenge.status == ChallengeStatus.pending &&
      challenge.receiverScore == null;
}
