import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/scoring_rules.dart';

void main() {
  const rules = ScoringRules();
  const s = Duration(seconds: 1);

  group('worked examples', () {
    test('instant correct answer with no streak scores 150', () {
      expect(
        rules.pointsFor(
          correct: true,
          timeTaken: Duration.zero,
          previousStreak: 0,
        ),
        150,
      );
    });
    test('correct answer at 10 s scores 125', () {
      expect(
        rules.pointsFor(correct: true, timeTaken: s * 10, previousStreak: 0),
        125,
      );
    });
    test('instant correct answer after 3 correct scores 195', () {
      expect(
        rules.pointsFor(
          correct: true,
          timeTaken: Duration.zero,
          previousStreak: 3,
        ),
        195,
      );
    });
    test('streak multiplier is capped: prev 5 and prev 10 both give 225', () {
      for (final prev in [5, 10]) {
        expect(
          rules.pointsFor(
            correct: true,
            timeTaken: Duration.zero,
            previousStreak: prev,
          ),
          225,
        );
      }
    });
    test('correct answer at the 20 s limit (timed out) scores 0', () {
      expect(
        rules.pointsFor(correct: true, timeTaken: s * 20, previousStreak: 0),
        0,
      );
    });
    test('wrong answer scores 0 regardless of streak or speed', () {
      expect(
        rules.pointsFor(
          correct: false,
          timeTaken: Duration.zero,
          previousStreak: 5,
        ),
        0,
      );
    });
  });

  group('streakMultiplierPercent', () {
    test('grows by 10 percent per previous correct answer', () {
      expect(rules.streakMultiplierPercent(0), 100);
      expect(rules.streakMultiplierPercent(1), 110);
      expect(rules.streakMultiplierPercent(3), 130);
      expect(rules.streakMultiplierPercent(4), 140);
    });
    test('is capped at 150 percent', () {
      expect(rules.streakMultiplierPercent(5), 150);
      expect(rules.streakMultiplierPercent(6), 150);
      expect(rules.streakMultiplierPercent(100), 150);
    });
    test('negative streak is treated as 0', () {
      expect(rules.streakMultiplierPercent(-3), 100);
    });
  });

  group('timeBonus', () {
    test('is 50 at 0 s', () => expect(rules.timeBonus(Duration.zero), 50));
    test('is 25 at 10 s', () => expect(rules.timeBonus(s * 10), 25));
    test('is 0 at 19.999 s', () {
      expect(rules.timeBonus(const Duration(milliseconds: 19999)), 0);
    });
    test('is 0 at exactly 20 s', () => expect(rules.timeBonus(s * 20), 0));
    test('is 0 beyond 20 s', () => expect(rules.timeBonus(s * 25), 0));
    test('negative durations are treated as 0 s', () {
      expect(rules.timeBonus(const Duration(seconds: -5)), 50);
    });
    test('never increases as time passes', () {
      var prev = 50;
      for (var ms = 0; ms <= 25000; ms += 250) {
        final b = rules.timeBonus(Duration(milliseconds: ms));
        expect(b, lessThanOrEqualTo(prev));
        expect(b, inInclusiveRange(0, 50));
        prev = b;
      }
    });
  });

  group('custom rules', () {
    const custom = ScoringRules(
      basePoints: 200,
      maxTimeBonus: 100,
      streakStepPercent: 50,
      maxMultiplierPercent: 200,
      questionDuration: Duration(seconds: 10),
    );
    test('use the custom base, bonus and duration', () {
      expect(custom.timeBonus(Duration.zero), 100);
      expect(custom.timeBonus(s * 5), 50);
      expect(custom.timeBonus(s * 10), 0);
      expect(
        custom.pointsFor(
          correct: true,
          timeTaken: Duration.zero,
          previousStreak: 0,
        ),
        300,
      );
    });
    test('use the custom streak step and cap', () {
      expect(custom.streakMultiplierPercent(1), 150);
      expect(custom.streakMultiplierPercent(5), 200);
      expect(
        custom.pointsFor(
          correct: true,
          timeTaken: Duration.zero,
          previousStreak: 2,
        ),
        600,
      );
    });
  });
}
