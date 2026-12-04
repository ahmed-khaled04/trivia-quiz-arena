import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_auth_repository.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/mock/mock_quiz_repository.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/daily_challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/features/home/view_models/home_view_model.dart';

/// Quiz repository whose daily challenge fails until [fail] is cleared.
class _FlakyQuizRepository implements QuizRepository {
  bool fail = true;
  int calls = 0;

  @override
  Future<DailyChallenge> getDailyChallenge() async {
    calls++;
    if (fail) throw Exception('offline');
    return DailyChallenge(
      date: DateTime(2026),
      categoryId: 9,
      category: 'General Knowledge',
      difficulty: Difficulty.easy,
      questionCount: 5,
    );
  }

  @override
  Future<List<Category>> getCategories() async => const [];

  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async => const [];
}

void main() {
  group('HomeViewModel', () {
    test('falls back to a guest display when nobody is signed in', () async {
      final vm = HomeViewModel(
        quizRepository: MockQuizRepository(),
        authRepository: MockAuthRepository(),
      );
      addTearDown(vm.dispose);

      await vm.load();

      expect(vm.displayName, HomeViewModel.guestName);
      expect(vm.avatarInitial, 'G');
      expect(vm.currentStreakDays, 0);
      expect(vm.bestStreakDays, 0);
      expect(vm.totalScore, 0);
      expect(vm.streakMessage, contains('start a streak'));
    });

    test('loads the daily challenge and the signed-in player', () async {
      final auth = MockAuthRepository();
      await auth.signIn('a@b.c', 'secret1');
      final vm = HomeViewModel(
        quizRepository: MockQuizRepository(),
        authRepository: auth,
      );
      addTearDown(vm.dispose);

      final future = vm.load();
      expect(vm.isLoading, isTrue);
      await future;

      const player = MockData.currentPlayer;
      expect(vm.isLoading, isFalse);
      expect(vm.errorMessage, isNull);
      expect(vm.hasData, isTrue);
      expect(vm.dailyChallenge!.questionCount, 10);
      expect(vm.displayName, player.nickname);
      expect(vm.avatarInitial, 'Q');
      expect(vm.currentStreakDays, player.currentStreakDays);
      expect(vm.bestStreakDays, player.bestStreakDays);
      expect(vm.totalScore, player.totalScore);
      // 5-day streak, best 12: 8 more days to beat it.
      expect(vm.streakMessage, '8 more days to beat your best!');
    });

    test('reports an error and recovers on refresh', () async {
      final quiz = _FlakyQuizRepository();
      final vm = HomeViewModel(
        quizRepository: quiz,
        authRepository: MockAuthRepository(),
      );
      addTearDown(vm.dispose);
      var notifications = 0;
      vm.addListener(() => notifications++);

      await vm.load();
      expect(vm.errorMessage, isNotNull);
      expect(vm.hasData, isFalse);
      expect(vm.isLoading, isFalse);

      quiz.fail = false;
      await vm.refresh();
      expect(vm.errorMessage, isNull);
      expect(vm.dailyChallenge!.category, 'General Knowledge');
      expect(notifications, greaterThanOrEqualTo(4));
    });

    test('concurrent loads share one request', () async {
      final quiz = _FlakyQuizRepository()..fail = false;
      final vm = HomeViewModel(
        quizRepository: quiz,
        authRepository: MockAuthRepository(),
      );
      addTearDown(vm.dispose);

      await Future.wait([vm.load(), vm.refresh()]);

      expect(quiz.calls, 1);
    });
  });
}
