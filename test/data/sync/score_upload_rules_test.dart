import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/sync/score_upload_rules.dart';

const _me = 'p_me';

ScoreUploadPlan _plan(int score, StoredScores stored) =>
    ScoreUploadRules.plan(playerId: _me, score: score, stored: stored);

StoredChallenge _challenge({
  String toUid = _me,
  ChallengeStatus status = ChallengeStatus.pending,
  int? receiverScore,
}) =>
    StoredChallenge(toUid: toUid, status: status, receiverScore: receiverScore);

void main() {
  group('no double counting', () {
    test('a match uploaded before writes nothing', () {
      final plan = _plan(
        500,
        StoredScores(
          alreadyUploaded: true,
          totalScore: 1000,
          weeklyBestScore: 100,
          challenge: _challenge(),
        ),
      );

      expect(plan, ScoreUploadPlan.skip);
      expect(plan.alreadyCounted, isTrue);
      expect(plan.marksUploaded, isFalse);
      expect(plan.totalScore, isNull);
      expect(plan.weeklyBestScore, isNull);
      expect(plan.challengeReceiverScore, isNull);
    });

    test('a new match is counted and marked as uploaded', () {
      final plan = _plan(500, const StoredScores(totalScore: 1000));

      expect(plan.alreadyCounted, isFalse);
      expect(plan.marksUploaded, isTrue);
    });

    test('a retry after a counted upload is skipped', () {
      // First upload: nothing stored yet.
      final first = _plan(300, const StoredScores());
      // The retry reads what the first upload wrote.
      final retry = _plan(
        300,
        StoredScores(
          alreadyUploaded: first.marksUploaded,
          totalScore: first.totalScore!,
          weeklyBestScore: first.weeklyBestScore,
        ),
      );

      expect(first.totalScore, 300);
      expect(retry, ScoreUploadPlan.skip);
    });
  });

  group('global total', () {
    test('adds the score to the stored total', () {
      expect(_plan(250, const StoredScores(totalScore: 1000)).totalScore, 1250);
    });

    test('starts from 0 for a player with no document', () {
      expect(_plan(250, const StoredScores()).totalScore, 250);
    });

    test('a score of 0 keeps the total', () {
      expect(_plan(0, const StoredScores(totalScore: 40)).totalScore, 40);
    });
  });

  group('best weekly score', () {
    test("a player's first score this week is their best", () {
      expect(_plan(300, const StoredScores()).weeklyBestScore, 300);
    });

    test('a higher score replaces the best', () {
      expect(
        _plan(500, const StoredScores(weeklyBestScore: 300)).weeklyBestScore,
        500,
      );
    });

    test('a lower score keeps the best', () {
      expect(
        _plan(200, const StoredScores(weeklyBestScore: 300)).weeklyBestScore,
        isNull,
      );
    });

    test('an equal score keeps the best', () {
      expect(
        _plan(300, const StoredScores(weeklyBestScore: 300)).weeklyBestScore,
        isNull,
      );
    });

    test('a lower score still adds to the global total', () {
      final plan = _plan(
        200,
        const StoredScores(totalScore: 1000, weeklyBestScore: 300),
      );

      expect(plan.totalScore, 1200);
      expect(plan.weeklyBestScore, isNull);
    });
  });

  group('first attempt only', () {
    test("the receiver's first attempt is saved", () {
      final plan = _plan(640, StoredScores(challenge: _challenge()));

      expect(plan.challengeReceiverScore, 640);
    });

    test('a later attempt does not change the result', () {
      final plan = _plan(
        900,
        StoredScores(
          challenge: _challenge(
            status: ChallengeStatus.completed,
            receiverScore: 640,
          ),
        ),
      );

      expect(plan.challengeReceiverScore, isNull);
    });

    test('a saved score blocks a write even if the status is pending', () {
      final plan = _plan(
        900,
        StoredScores(challenge: _challenge(receiverScore: 640)),
      );

      expect(plan.challengeReceiverScore, isNull);
    });

    test('an expired challenge is not changed', () {
      final plan = _plan(
        640,
        StoredScores(challenge: _challenge(status: ChallengeStatus.expired)),
      );

      expect(plan.challengeReceiverScore, isNull);
    });

    test('only the receiver can answer a challenge', () {
      final plan = _plan(
        640,
        StoredScores(challenge: _challenge(toUid: 'p_someone_else')),
      );

      expect(plan.challengeReceiverScore, isNull);
    });

    test('a challenge match still counts on the leaderboards', () {
      final plan = _plan(
        640,
        StoredScores(
          totalScore: 1000,
          weeklyBestScore: 500,
          challenge: _challenge(),
        ),
      );

      expect(plan.totalScore, 1640);
      expect(plan.weeklyBestScore, 640);
      expect(plan.challengeReceiverScore, 640);
    });

    test('a normal match leaves challenges alone', () {
      expect(_plan(640, const StoredScores()).challengeReceiverScore, isNull);
    });

    test('a retried challenge upload is skipped completely', () {
      final plan = _plan(
        640,
        StoredScores(alreadyUploaded: true, challenge: _challenge()),
      );

      expect(plan, ScoreUploadPlan.skip);
    });
  });

  test('a negative score is rejected', () {
    expect(() => _plan(-1, const StoredScores()), throwsArgumentError);
  });
}
