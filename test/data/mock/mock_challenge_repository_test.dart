import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_challenge_repository.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/models/difficulty.dart';

void main() {
  final repo = MockChallengeRepository();

  group('getChallengeQuestions', () {
    test('returns the same questions every time', () async {
      final first = await repo.getChallengeQuestions('c4');
      final second = await repo.getChallengeQuestions('c4');

      expect([for (final q in second) q.id], [for (final q in first) q.id]);
    });

    test("uses the challenge's category, count and difficulty first", () async {
      // c4: PixelPirate's 10 medium Video Games questions.
      final questions = await repo.getChallengeQuestions('c4');

      expect(questions, hasLength(10));
      expect(questions.map((q) => q.id).toSet(), hasLength(10));
      expect(
        questions.every((q) => q.category == 'Entertainment: Video Games'),
        isTrue,
      );
      // Medium ones come first; other difficulties only fill the rest.
      final firstOther = questions.indexWhere(
        (q) => q.difficulty != Difficulty.medium,
      );
      if (firstOther != -1) {
        expect(
          questions
              .skip(firstOther)
              .every((q) => q.difficulty != Difficulty.medium),
          isTrue,
        );
      }
    });

    test('every mock challenge has its full set of questions', () async {
      for (final c in [
        ...MockData.sentChallenges,
        ...MockData.receivedChallenges,
      ]) {
        final questions = await repo.getChallengeQuestions(c.id);
        expect(questions, hasLength(c.questionCount), reason: c.id);
      }
    });

    test('an unknown challenge has no questions', () async {
      expect(await repo.getChallengeQuestions('nope'), isEmpty);
    });
  });
}
