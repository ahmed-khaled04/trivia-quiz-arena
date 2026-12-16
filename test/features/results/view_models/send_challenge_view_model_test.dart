import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/features/results/view_models/send_challenge_view_model.dart';

List<Question> _questions(int count) => [
  for (var i = 0; i < count; i++)
    Question(
      id: 'q$i',
      category: 'Science',
      difficulty: Difficulty.hard,
      text: 'Question $i',
      correctAnswer: 'A',
      incorrectAnswers: const ['B', 'C', 'D'],
    ),
];

/// Records each send; throws [error] when set; waits for [gate] when set.
class _FakeChallengeRepository implements ChallengeRepository {
  Object? error;
  Completer<void>? gate;
  final sends = <Map<String, Object?>>[];

  @override
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required List<Question> questions,
    required int senderScore,
  }) async {
    sends.add({
      'toNickname': toNickname,
      'category': category,
      'difficulty': difficulty,
      'questions': questions,
      'senderScore': senderScore,
    });
    await gate?.future;
    final failure = error;
    if (failure != null) throw failure;
    return Challenge(
      id: 'c${sends.length}',
      fromNickname: 'QuizNinja',
      toNickname: toNickname,
      category: category,
      difficulty: difficulty,
      questionCount: questions.length,
      createdAt: DateTime(2026, 12, 16),
      status: ChallengeStatus.pending,
      senderScore: senderScore,
    );
  }

  @override
  Future<List<Challenge>> getSentChallenges() => throw UnimplementedError();

  @override
  Future<List<Challenge>> getReceivedChallenges() => throw UnimplementedError();

  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) =>
      throw UnimplementedError();
}

GameConfig _config({
  GameMode mode = GameMode.challenge,
  String? friendNickname = 'WiseOwl',
  String? challengeId,
}) => GameConfig(
  mode: mode,
  categoryName: 'Science',
  difficulty: Difficulty.hard,
  questionCount: 5,
  friendNickname: friendNickname,
  challengeId: challengeId,
);

void main() {
  late _FakeChallengeRepository repository;

  setUp(() => repository = _FakeChallengeRepository());

  SendChallengeViewModel? forGame(GameConfig config, {int questions = 5}) {
    final vm = SendChallengeViewModel.forGame(
      challengeRepository: repository,
      config: config,
      questions: _questions(questions),
      score: 640,
    );
    if (vm != null) addTearDown(vm.dispose);
    return vm;
  }

  group('forGame', () {
    test('offers sending for a new challenge with a friend', () {
      final vm = forGame(_config(friendNickname: ' WiseOwl '))!;

      expect(vm.friendNickname, 'WiseOwl');
      expect(vm.category, 'Science');
      expect(vm.difficulty, Difficulty.hard);
      expect(vm.questions, hasLength(5));
      expect(vm.score, 640);
      expect(vm.canSend, isTrue);
    });

    test('not for a received challenge being answered', () {
      expect(forGame(_config(challengeId: 'c7')), isNull);
    });

    test('not for other modes', () {
      expect(forGame(_config(mode: GameMode.solo)), isNull);
      expect(forGame(_config(mode: GameMode.customPack)), isNull);
    });

    test('not without a friend nickname', () {
      expect(forGame(_config(friendNickname: null)), isNull);
      expect(forGame(_config(friendNickname: '  ')), isNull);
    });

    test('not with fewer questions than a game needs', () {
      expect(
        forGame(_config(), questions: GameConfig.minQuestions - 1),
        isNull,
      );
    });
  });

  test('sends the played questions and score to the friend', () async {
    final vm = forGame(_config())!;

    final ok = await vm.send();

    expect(ok, isTrue);
    final sent = repository.sends.single;
    expect(sent['toNickname'], 'WiseOwl');
    expect(sent['category'], 'Science');
    expect(sent['difficulty'], Difficulty.hard);
    expect((sent['questions']! as List<Question>).map((q) => q.id), [
      'q0',
      'q1',
      'q2',
      'q3',
      'q4',
    ]);
    expect(sent['senderScore'], 640);
    expect(vm.isSent, isTrue);
    expect(vm.sent?.toNickname, 'WiseOwl');
    expect(vm.errorMessage, isNull);
    expect(vm.canSend, isFalse);
  });

  test('shows a sending state and ignores double taps', () async {
    final vm = forGame(_config())!;
    repository.gate = Completer<void>();

    final first = vm.send();
    expect(vm.isSending, isTrue);
    expect(vm.canSend, isFalse);
    expect(await vm.send(), isFalse);

    repository.gate!.complete();
    expect(await first, isTrue);
    expect(vm.isSending, isFalse);
    expect(await vm.send(), isFalse);
    expect(repository.sends, hasLength(1));
  });

  test("shows the repository's message without the Exception prefix", () async {
    final vm = forGame(_config())!;
    repository.error = Exception('No player is called "WiseOwl".');

    expect(await vm.send(), isFalse);

    expect(vm.errorMessage, 'No player is called "WiseOwl".');
    expect(vm.isSent, isFalse);
    expect(vm.canSend, isTrue);
  });

  test('other failures get the generic message', () async {
    final vm = forGame(_config())!;
    repository.error = TimeoutException('slow');

    expect(await vm.send(), isFalse);
    expect(vm.errorMessage, SendChallengeViewModel.genericError);

    repository.error = StateError('broken');
    expect(await vm.send(), isFalse);
    expect(vm.errorMessage, SendChallengeViewModel.genericError);
  });

  test('a corrected nickname is used for the retry', () async {
    final vm = forGame(_config(friendNickname: 'WiseOwI'))!;
    repository.error = Exception('No player is called "WiseOwI".');
    await vm.send();

    vm.setFriendNickname(' WiseOwl ');
    expect(vm.errorMessage, isNull);
    repository.error = null;

    expect(await vm.send(), isTrue);
    expect(repository.sends.last['toNickname'], 'WiseOwl');
  });

  test('an invalid nickname cannot be sent', () {
    final vm = forGame(_config())!;

    vm.setFriendNickname('ab');
    expect(vm.nicknameError, isNotNull);
    expect(vm.canSend, isFalse);

    vm.setFriendNickname('');
    expect(vm.nicknameError, isNull);
    expect(vm.canSend, isFalse);
  });

  test('the nickname cannot change once sent', () async {
    final vm = forGame(_config())!;
    await vm.send();

    vm.setFriendNickname('SomeoneElse');

    expect(vm.friendNickname, 'WiseOwl');
  });
}
