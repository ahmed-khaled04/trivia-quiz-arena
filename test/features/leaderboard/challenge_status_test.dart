import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/theme/theme_context.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/features/leaderboard/widgets/challenge_status.dart';

/// A challenge between QuizNinja (the current player) and PixelPirate.
/// [received] means PixelPirate sent it; otherwise QuizNinja did.
Challenge _challenge({
  bool received = false,
  ChallengeStatus status = ChallengeStatus.completed,
  int senderScore = 500,
  int? receiverScore,
}) => Challenge(
  id: 'c1',
  fromNickname: received ? 'PixelPirate' : 'QuizNinja',
  toNickname: received ? 'QuizNinja' : 'PixelPirate',
  category: 'History',
  difficulty: Difficulty.medium,
  questionCount: 10,
  createdAt: DateTime(2026, 12, 13),
  status: status,
  senderScore: senderScore,
  receiverScore: receiverScore,
  direction: received ? ChallengeDirection.received : ChallengeDirection.sent,
);

ChallengeOutcome _outcome({
  bool received = false,
  ChallengeStatus status = ChallengeStatus.completed,
  int senderScore = 500,
  int? receiverScore,
}) => ChallengeOutcome.of(
  _challenge(
    received: received,
    status: status,
    senderScore: senderScore,
    receiverScore: receiverScore,
  ),
);

void main() {
  group('ChallengeScores', () {
    test('a sent challenge: my score is the sender\'s', () {
      final c = _challenge(senderScore: 700, receiverScore: 650);
      expect(c.myScore, 700);
      expect(c.opponentScore, 650);
    });

    test('a received challenge: my score is the receiver\'s', () {
      final c = _challenge(
        received: true,
        senderScore: 700,
        receiverScore: 650,
      );
      expect(c.myScore, 650);
      expect(c.opponentScore, 700);
    });

    test('a score is null until that player has played', () {
      expect(_challenge(receiverScore: null).opponentScore, isNull);
      expect(_challenge(received: true, receiverScore: null).myScore, isNull);
    });
  });

  group('ChallengeOutcome.of: not played yet', () {
    test('sent and pending: waiting for the opponent', () {
      expect(
        _outcome(status: ChallengeStatus.pending),
        ChallengeOutcome.waiting,
      );
    });

    test('received and pending: the player\'s turn', () {
      expect(
        _outcome(received: true, status: ChallengeStatus.pending),
        ChallengeOutcome.yourTurn,
      );
    });

    test('expired, whoever sent it and whatever the scores', () {
      for (final received in [false, true]) {
        expect(
          _outcome(
            received: received,
            status: ChallengeStatus.expired,
            receiverScore: 900,
          ),
          ChallengeOutcome.expired,
        );
      }
    });
  });

  group('ChallengeOutcome.of: completed, as the sender', () {
    test('a higher score wins', () {
      expect(
        _outcome(senderScore: 700, receiverScore: 650),
        ChallengeOutcome.won,
      );
    });

    test('a lower score loses', () {
      expect(
        _outcome(senderScore: 650, receiverScore: 700),
        ChallengeOutcome.lost,
      );
    });

    test('the same score is a tie', () {
      expect(
        _outcome(senderScore: 700, receiverScore: 700),
        ChallengeOutcome.tied,
      );
    });

    test('one point decides it', () {
      expect(
        _outcome(senderScore: 701, receiverScore: 700),
        ChallengeOutcome.won,
      );
      expect(
        _outcome(senderScore: 700, receiverScore: 701),
        ChallengeOutcome.lost,
      );
    });
  });

  group('ChallengeOutcome.of: completed, as the receiver', () {
    test('a higher score wins', () {
      expect(
        _outcome(received: true, senderScore: 650, receiverScore: 700),
        ChallengeOutcome.won,
      );
    });

    test('a lower score loses', () {
      expect(
        _outcome(received: true, senderScore: 700, receiverScore: 650),
        ChallengeOutcome.lost,
      );
    });

    test('the same score is a tie', () {
      expect(
        _outcome(received: true, senderScore: 700, receiverScore: 700),
        ChallengeOutcome.tied,
      );
    });
  });

  group('ChallengeOutcome.of: zero and missing scores', () {
    test('both scoring 0 is a tie', () {
      expect(_outcome(senderScore: 0, receiverScore: 0), ChallengeOutcome.tied);
    });

    test('a missing score on a completed challenge counts as 0', () {
      expect(_outcome(senderScore: 300), ChallengeOutcome.won);
      expect(_outcome(received: true, senderScore: 300), ChallengeOutcome.lost);
    });
  });

  group('ChallengeStatusStyle', () {
    testWidgets('each outcome has its own label, icon and colour', (
      tester,
    ) async {
      final cases = {
        _challenge(status: ChallengeStatus.pending): 'Waiting',
        _challenge(received: true, status: ChallengeStatus.pending):
            'Your turn',
        _challenge(status: ChallengeStatus.expired): 'Expired',
        _challenge(senderScore: 700, receiverScore: 650): 'Won',
        _challenge(senderScore: 650, receiverScore: 700): 'Lost',
        _challenge(senderScore: 700, receiverScore: 700): 'Tied',
      };
      final styles = <String, ChallengeStatusStyle>{};
      late Color correct;
      late Color wrong;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              for (final MapEntry(key: c, value: label) in cases.entries) {
                styles[label] = ChallengeStatusStyle.of(context, c);
              }
              correct = context.quizColors.correct;
              wrong = context.quizColors.wrong;
              return const SizedBox();
            },
          ),
        ),
      );

      for (final MapEntry(key: label, value: style) in styles.entries) {
        expect(style.label, label);
      }
      expect({for (final s in styles.values) s.icon}, hasLength(cases.length));
      expect(styles['Won']!.color, correct);
      expect(styles['Lost']!.color, wrong);
    });
  });
}
