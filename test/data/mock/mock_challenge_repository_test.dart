import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_challenge_repository.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';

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

  group('sendChallenge', () {
    // Three questions in an order no picking rule would give.
    final played = [
      MockData.questions[2],
      MockData.questions[0],
      MockData.questions[1],
    ];

    Future<Challenge> send(
      MockChallengeRepository repo, {
      String toNickname = 'TriviaQueen',
      List<Question>? questions,
    }) => repo.sendChallenge(
      toNickname: toNickname,
      category: 'Science & Nature',
      difficulty: Difficulty.hard,
      questions: questions ?? played,
      senderScore: 640,
    );

    List<String> ids(List<Question> questions) => [
      for (final q in questions) q.id,
    ];

    test('the friend gets the exact questions, in order', () async {
      final repo = MockChallengeRepository();

      final challenge = await send(repo);

      expect(ids(await repo.getChallengeQuestions(challenge.id)), ids(played));
    });

    test('creates a pending challenge from the sender', () async {
      final challenge = await send(MockChallengeRepository());

      expect(challenge.fromNickname, MockData.currentPlayer.nickname);
      expect(challenge.toNickname, 'TriviaQueen');
      expect(challenge.category, 'Science & Nature');
      expect(challenge.difficulty, Difficulty.hard);
      expect(challenge.questionCount, played.length);
      expect(challenge.senderScore, 640);
      expect(challenge.receiverScore, isNull);
      expect(challenge.status, ChallengeStatus.pending);
      expect(challenge.direction, ChallengeDirection.sent);
    });

    test('is listed first among the sent challenges', () async {
      final repo = MockChallengeRepository();

      final challenge = await send(repo);
      final sent = await repo.getSentChallenges();

      expect(sent.first, challenge);
      expect(sent, hasLength(MockData.sentChallenges.length + 1));
    });

    test('later changes to the played list do not change the set', () async {
      final repo = MockChallengeRepository();
      final questions = [...played];

      final challenge = await send(repo, questions: questions);
      questions.clear();

      expect(ids(await repo.getChallengeQuestions(challenge.id)), ids(played));
    });

    test('finds the friend whatever the case and spaces', () async {
      final challenge = await send(
        MockChallengeRepository(),
        toNickname: '  triviaQUEEN ',
      );

      expect(challenge.toNickname, 'TriviaQueen');
    });

    test('needs at least one question', () async {
      final repo = MockChallengeRepository();

      await expectLater(send(repo, questions: []), throwsArgumentError);
      expect(await repo.getSentChallenges(), MockData.sentChallenges);
    });

    test('rejects a nickname nobody has', () async {
      final repo = MockChallengeRepository();

      await expectLater(
        send(repo, toNickname: 'NoSuchPlayer'),
        throwsA(isA<Exception>()),
      );
      expect(await repo.getSentChallenges(), MockData.sentChallenges);
    });

    test("rejects the sender's own nickname", () async {
      final repo = MockChallengeRepository();

      await expectLater(
        send(repo, toNickname: MockData.currentPlayer.nickname.toLowerCase()),
        throwsA(isA<Exception>()),
      );
      expect(await repo.getSentChallenges(), MockData.sentChallenges);
    });
  });
}
