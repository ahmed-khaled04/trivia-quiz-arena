import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/gameplay_prefs.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/features/leaderboard/view_models/challenge_details_view_model.dart';

Question _question(int i) => Question(
  id: 'q$i',
  category: 'Geography',
  difficulty: Difficulty.hard,
  text: 'Question $i',
  correctAnswer: 'A',
  incorrectAnswers: const ['B', 'C', 'D'],
);

/// Answers with [result] (or throws while [fail] is set); when [gate] is
/// set, waits for it first. Records the ids it was asked for.
class _FakeChallengeRepository implements ChallengeRepository {
  List<Question> result = [for (var i = 0; i < 8; i++) _question(i)];
  bool fail = false;
  Completer<void>? gate;
  final requested = <String>[];

  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) async {
    requested.add(challengeId);
    await gate?.future;
    if (fail) throw Exception('offline');
    return result;
  }

  @override
  Future<List<Challenge>> getSentChallenges() => throw UnimplementedError();

  @override
  Future<List<Challenge>> getReceivedChallenges() => throw UnimplementedError();

  @override
  Future<Challenge> sendChallenge({
    required String toNickname,
    required String category,
    required Difficulty difficulty,
    required List<Question> questions,
    required int senderScore,
  }) => throw UnimplementedError();
}

Challenge _challenge({
  ChallengeStatus status = ChallengeStatus.pending,
  bool received = true,
}) => Challenge(
  id: 'c7',
  fromNickname: received ? 'PixelPirate' : 'QuizNinja',
  toNickname: received ? 'QuizNinja' : 'PixelPirate',
  category: 'Geography',
  difficulty: Difficulty.hard,
  questionCount: 8,
  createdAt: DateTime(2026, 12, 1),
  status: status,
  senderScore: 700,
  direction: received ? ChallengeDirection.received : ChallengeDirection.sent,
);

void main() {
  late _FakeChallengeRepository repo;

  setUp(() => repo = _FakeChallengeRepository());

  ChallengeDetailsViewModel vm(
    Challenge challenge, {
    GameplayPrefs prefs = const GameplayPrefs(),
  }) {
    final vm = ChallengeDetailsViewModel(
      challenge: challenge,
      challengeRepository: repo,
      gameplayPrefs: prefs,
    );
    addTearDown(vm.dispose);
    return vm;
  }

  test('only a received, pending challenge can be played', () {
    expect(vm(_challenge()).canPlay, isTrue);
    expect(vm(_challenge(received: false)).canPlay, isFalse);
    expect(vm(_challenge(status: ChallengeStatus.completed)).canPlay, isFalse);
    expect(vm(_challenge(status: ChallengeStatus.expired)).canPlay, isFalse);
  });

  test('the game uses the challenge settings and a fixed timer', () {
    final config = vm(
      _challenge(),
      prefs: const GameplayPrefs(
        secondsPerQuestion: 10,
        showCorrectAnswer: false,
        vibrateOnAnswer: false,
      ),
    ).gameConfig;

    expect(config.mode, GameMode.challenge);
    expect(config.categoryName, 'Geography');
    expect(config.difficulty, Difficulty.hard);
    expect(config.questionCount, 8);
    expect(config.isValid, isTrue);
    // Both players get the same time, whatever the player's own setting.
    expect(config.secondsPerQuestion, 20);
    expect(config.showCorrectAnswer, isFalse);
    expect(config.vibrateOnAnswer, isFalse);
    // The score is queued with the challenge, so only the first attempt
    // counts.
    expect(config.challengeId, 'c7');
  });

  test("fetches this challenge's questions", () async {
    final model = vm(_challenge());

    final questions = await model.prepareQuestions();

    expect(repo.requested, ['c7']);
    expect(questions, hasLength(8));
    expect(model.errorMessage, isNull);
  });

  test('is preparing while fetching and ignores a second tap', () async {
    final model = vm(_challenge());
    repo.gate = Completer<void>();

    final first = model.prepareQuestions();
    expect(model.isPreparing, isTrue);
    expect(await model.prepareQuestions(), isNull);

    repo.gate!.complete();
    expect(await first, hasLength(8));
    expect(model.isPreparing, isFalse);
    expect(repo.requested, hasLength(1));
  });

  test('a failed or empty fetch gives an error that a retry clears', () async {
    final model = vm(_challenge());

    repo.fail = true;
    expect(await model.prepareQuestions(), isNull);
    expect(model.errorMessage, ChallengeDetailsViewModel.loadError);

    repo
      ..fail = false
      ..result = [];
    expect(await model.prepareQuestions(), isNull);
    expect(model.errorMessage, ChallengeDetailsViewModel.loadError);

    repo.result = [_question(1)];
    expect(await model.prepareQuestions(), hasLength(1));
    expect(model.errorMessage, isNull);
  });

  test('a challenge that cannot be played fetches nothing', () async {
    final model = vm(_challenge(received: false));

    expect(await model.prepareQuestions(), isNull);
    expect(repo.requested, isEmpty);
  });

  test('finishing after dispose does not throw', () async {
    final model = ChallengeDetailsViewModel(
      challenge: _challenge(),
      challengeRepository: repo,
    );
    repo.gate = Completer<void>();
    final pending = model.prepareQuestions();
    model.dispose();

    repo.gate!.complete();
    expect(await pending, hasLength(8));
  });
}
