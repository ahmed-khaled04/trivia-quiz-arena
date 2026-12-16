import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/material.dart' show ThemeMode;
import 'package:quiz_arena/core/game/game_config.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/daily_challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/gameplay_prefs.dart';
import 'package:quiz_arena/data/models/settings_preferences.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';

const testCategories = [
  Category(id: 9, name: 'General Knowledge'),
  Category(id: 22, name: 'Geography'),
  Category(id: 18, name: 'Science: Computers'),
];

/// A pack with [count] valid questions.
QuestionPack testPack(String id, int count, {String author = 'QuizMaster'}) =>
    QuestionPack(
      id: id,
      title: 'Pack $id',
      description: '',
      authorName: author,
      updatedAt: DateTime(2026),
      questions: [
        for (var i = 0; i < count; i++)
          PackQuestion(
            id: '$id-q$i',
            text: 'Question $i?',
            options: ['A$i', 'B$i', 'C$i', 'D$i'],
            correctIndex: i % 4,
          ),
      ],
    );

/// Quiz repository answering instantly; categories fail while [fail] is set.
class FakeQuizRepository implements QuizRepository {
  FakeQuizRepository({this.fail = false});

  bool fail;

  /// Thrown while [fail] is set.
  Exception error = Exception('offline');
  int categoryCalls = 0;

  @override
  Future<List<Category>> getCategories() async {
    categoryCalls++;
    if (fail) throw error;
    return testCategories;
  }

  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async => const [];

  @override
  Future<DailyChallenge> getDailyChallenge() => throw UnimplementedError();
}

/// Pack repository answering instantly with fixed packs.
class FakePackRepository implements PackRepository {
  FakePackRepository({List<QuestionPack>? mine, List<QuestionPack>? shared})
    : mine = mine ?? [testPack('mine', 6)],
      shared = shared ?? [testPack('shared', 5, author: 'WiseOwl')];

  final List<QuestionPack> mine;
  final List<QuestionPack> shared;

  @override
  Future<List<QuestionPack>> getMyPacks() async => mine;

  @override
  Future<List<QuestionPack>> getSharedPacks() async => shared;

  @override
  Future<QuestionPack> savePack(QuestionPack pack) =>
      throw UnimplementedError();

  @override
  Future<void> deletePack(String id) => throw UnimplementedError();

  @override
  Future<QuestionPack> sharePack(String id) => throw UnimplementedError();
}

/// Records start calls; succeeds unless [succeed] is false.
class FakeGameViewModel extends ChangeNotifier implements GameViewModel {
  bool succeed = true;
  bool _loading = false;
  String? _error;
  final List<GameConfig> startedConfigs = [];
  List<Question>? startedQuestions;

  @override
  bool get isLoading => _loading;

  @override
  String? get errorMessage => _error;

  @override
  Future<bool> startGame(GameConfig config) => _start(config);

  @override
  Future<bool> startWithQuestions(GameConfig config, List<Question> questions) {
    startedQuestions = questions;
    return _start(config);
  }

  Future<bool> _start(GameConfig config) async {
    startedConfigs.add(config);
    _loading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    _loading = false;
    _error = succeed ? null : 'No questions found.';
    notifyListeners();
    return succeed;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Keeps settings in memory; starts with the default gameplay preferences.
class FakeSettingsRepository implements SettingsRepository {
  GameplayPrefs gameplayPrefs = const GameplayPrefs();
  ThemeMode themeMode = ThemeMode.system;
  SettingsLanguage language = SettingsLanguage.english;
  Set<NotificationPreference> notificationPrefs = {};
  bool onboardingSeen = true;
  String? apiToken;

  @override
  ThemeMode loadThemeMode() => themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async => themeMode = mode;

  @override
  SettingsLanguage loadLanguage() => language;

  @override
  Future<void> saveLanguage(SettingsLanguage value) async => language = value;

  @override
  Set<NotificationPreference> loadNotificationPrefs() => notificationPrefs;

  @override
  Future<void> saveNotificationPrefs(
    Set<NotificationPreference> enabled,
  ) async => notificationPrefs = enabled;

  @override
  bool hasSeenOnboarding() => onboardingSeen;

  @override
  Future<void> markOnboardingSeen() async => onboardingSeen = true;

  @override
  GameplayPrefs loadGameplayPrefs() => gameplayPrefs;

  @override
  Future<void> saveGameplayPrefs(GameplayPrefs prefs) async =>
      gameplayPrefs = prefs;

  @override
  String? loadApiToken() => apiToken;

  @override
  Future<void> saveApiToken(String? token) async => apiToken = token;
}
