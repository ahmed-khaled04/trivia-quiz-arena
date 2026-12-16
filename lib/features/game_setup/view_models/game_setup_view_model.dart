import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../../../core/game/game_config.dart';
import '../../../core/game/scoring_rules.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/category.dart';
import '../../../data/models/difficulty.dart';
import '../../../data/models/game_mode.dart';
import '../../../data/models/gameplay_prefs.dart';
import '../../../data/models/question.dart';
import '../../../data/models/question_pack.dart';
import '../../../data/remote/api_exception.dart';
import '../../../data/repositories/pack_repository.dart';
import '../../../data/repositories/quiz_repository.dart';

/// State of the Game Setup screen: category (or pack), difficulty, question
/// count, pass-and-play player names and the challenged friend.
///
/// Screen-scoped: GameSetupView creates it and calls [load] once. Every
/// selection lives here, so a rotation or layout switch keeps it.
///
/// "Play again" passes the previous game's settings as [initialConfig]; see
/// [_applyInitialConfig] for what is restored.
class GameSetupViewModel extends ChangeNotifier {
  GameSetupViewModel({
    required this.mode,
    required this._quizRepository,
    required this._packRepository,
    GameConfig? initialConfig,
    this._gameplayPrefs = const GameplayPrefs(),
  }) : _playerNames = [
         for (var i = 1; i <= GameConfig.minPlayers; i++) 'Player $i',
       ] {
    if (initialConfig != null && initialConfig.mode == mode) {
      _applyInitialConfig(initialConfig);
    }
  }

  /// Shown as the category when none is picked.
  static const anyCategoryName = 'Any category';

  /// Player name used by the single-player modes.
  static const singlePlayerName = 'You';

  /// Quick-pick question counts shown under the slider.
  static const quickCounts = [5, 10, 20, 30, 50];

  static const defaultQuestionCount = 10;

  /// How the game will be played (from the `?mode=` route param).
  final GameMode mode;

  final QuizRepository _quizRepository;
  final PackRepository _packRepository;

  /// Saved on the Gameplay Preferences page; applied in [buildConfig].
  final GameplayPrefs _gameplayPrefs;

  bool _isLoading = false;
  String? _loadError;
  List<Category> _categories = const [];
  List<QuestionPack> _myPacks = const [];
  List<QuestionPack> _sharedPacks = const [];
  Future<void>? _pendingLoad;
  bool _disposed = false;

  Category? _selectedCategory;
  QuestionPack? _selectedPack;
  Difficulty _difficulty = Difficulty.medium;
  int _questionCount = defaultQuestionCount;
  final List<String> _playerNames;
  String _friendNickname = '';

  /// Title of the pack to re-select once packs load ("Play again" on a
  /// custom-pack game). Configs only keep the pack title, not its id.
  String? _pendingPackTitle;

  /// Pre-fills the selections from a previous game's [config]: difficulty,
  /// question count, pass-and-play names, the challenged friend and the
  /// category (matched by id once categories load) or the pack (matched by
  /// title once packs load).
  /// Anything that cannot be restored keeps its default.
  void _applyInitialConfig(GameConfig config) {
    _difficulty = config.difficulty;
    _questionCount = config.questionCount.clamp(
      GameConfig.minQuestions,
      GameConfig.maxQuestions,
    );
    final names = config.playerNames;
    if (isPassAndPlay &&
        names.length >= GameConfig.minPlayers &&
        names.length <= GameConfig.maxPlayers) {
      _playerNames
        ..clear()
        ..addAll(names);
    }
    if (isChallenge) _friendNickname = config.friendNickname ?? '';
    final categoryId = config.categoryId;
    if (usesPacks) {
      _pendingPackTitle = config.categoryName;
    } else if (categoryId != null) {
      // Kept until load() replaces it with the loaded category of that id.
      _selectedCategory = Category(id: categoryId, name: config.categoryName);
    }
  }

  // ---- Loading ----

  /// True while categories (or packs, in custom-pack mode) are loading.
  bool get isLoading => _isLoading;

  /// User-facing error from the last load, or null.
  String? get loadError => _loadError;

  /// Custom-pack mode picks a pack instead of a category.
  bool get usesPacks => mode == GameMode.customPack;

  bool get isPassAndPlay => mode == GameMode.passAndPlay;
  bool get isChallenge => mode == GameMode.challenge;

  List<Category> get categories => _categories;
  List<QuestionPack> get myPacks => _myPacks;
  List<QuestionPack> get sharedPacks => _sharedPacks;

  /// Loads categories, or the player's and shared packs in custom-pack mode.
  /// Calls made while a load is running share it.
  Future<void> load() => _pendingLoad ??= _load().whenComplete(() {
    _pendingLoad = null;
  });

  /// Retry button after a failed load.
  Future<void> retry() => load();

  Future<void> _load() async {
    _isLoading = true;
    _loadError = null;
    _notify();
    try {
      if (usesPacks) {
        final results = await Future.wait([
          _packRepository.getMyPacks(),
          _packRepository.getSharedPacks(),
        ]);
        _myPacks = results[0];
        _sharedPacks = results[1];
        // Keep the selection if the pack still exists after a reload.
        final selectedId = _selectedPack?.id;
        _selectedPack = null;
        for (final p in [..._myPacks, ..._sharedPacks]) {
          if (p.id == selectedId) _selectedPack = p;
        }
        // "Play again": re-select the previous game's pack by title.
        final pendingTitle = _pendingPackTitle;
        _pendingPackTitle = null;
        if (_selectedPack == null && pendingTitle != null) {
          for (final p in [..._myPacks, ..._sharedPacks]) {
            if (p.title == pendingTitle) {
              _selectedPack = p;
              break;
            }
          }
        }
      } else {
        _categories = await _quizRepository.getCategories();
        // Keep the selection (matched by id) if it still exists.
        final selectedId = _selectedCategory?.id;
        _selectedCategory = null;
        for (final c in _categories) {
          if (c.id == selectedId) _selectedCategory = c;
        }
      }
    } on ApiException catch (e) {
      _loadError = e.message;
    } catch (_) {
      _loadError = usesPacks
          ? "Couldn't load your packs. Please try again."
          : "Couldn't load categories. Please try again.";
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  // ---- Selections ----

  /// Null means "Any category".
  Category? get selectedCategory => _selectedCategory;

  void selectCategory(Category? category) {
    if (category == _selectedCategory) return;
    _selectedCategory = category;
    _notify();
  }

  QuestionPack? get selectedPack => _selectedPack;

  void selectPack(QuestionPack pack) {
    if (pack.id == _selectedPack?.id) return;
    _selectedPack = pack;
    _notify();
  }

  Difficulty get difficulty => _difficulty;

  /// Difficulty sent to the game. Packs have none of their own (the picker
  /// is hidden there), so custom-pack games always use medium.
  Difficulty get effectiveDifficulty =>
      usesPacks ? Difficulty.medium : _difficulty;

  void setDifficulty(Difficulty value) {
    if (value == _difficulty) return;
    _difficulty = value;
    _notify();
  }

  /// Requested number of questions (ignored in custom-pack mode, where the
  /// pack decides; see [effectiveQuestionCount]).
  int get questionCount => _questionCount;

  /// Sets the count, clamped to the GameConfig limits.
  void setQuestionCount(int value) {
    final clamped = value.clamp(
      GameConfig.minQuestions,
      GameConfig.maxQuestions,
    );
    if (clamped == _questionCount) return;
    _questionCount = clamped;
    _notify();
  }

  /// The count the game will use: the pack size (clamped to the limits) in
  /// custom-pack mode, otherwise [questionCount].
  int get effectiveQuestionCount {
    final pack = _selectedPack;
    if (!usesPacks || pack == null) return _questionCount;
    return pack.questions.length.clamp(
      GameConfig.minQuestions,
      GameConfig.maxQuestions,
    );
  }

  // ---- Pass & Play players ----

  /// Current names in turn order (as typed, not trimmed).
  List<String> get playerNames => List.unmodifiable(_playerNames);

  int get playerCount => _playerNames.length;
  bool get canAddPlayer => _playerNames.length < GameConfig.maxPlayers;
  bool get canRemovePlayer => _playerNames.length > GameConfig.minPlayers;

  /// Adds a player with a default "Player N" name not used yet. Returns the
  /// new name, or null when already at the maximum.
  String? addPlayer() {
    if (!canAddPlayer) return null;
    final taken = {for (final n in _playerNames) n.trim().toLowerCase()};
    var n = _playerNames.length + 1;
    while (taken.contains('player $n')) {
      n++;
    }
    final name = 'Player $n';
    _playerNames.add(name);
    _notify();
    return name;
  }

  /// Removes the player at [index]; returns false at the minimum.
  bool removePlayer(int index) {
    if (!canRemovePlayer || index < 0 || index >= _playerNames.length) {
      return false;
    }
    _playerNames.removeAt(index);
    _notify();
    return true;
  }

  void setPlayerName(int index, String name) {
    if (index < 0 || index >= _playerNames.length) return;
    if (_playerNames[index] == name) return;
    _playerNames[index] = name;
    _notify();
  }

  /// Inline error for one name field: empty, or the same as an earlier name
  /// (case-insensitive, ignoring surrounding spaces).
  String? playerNameError(int index) {
    final name = _playerNames[index].trim().toLowerCase();
    if (name.isEmpty) return 'Enter a name';
    for (var i = 0; i < index; i++) {
      if (_playerNames[i].trim().toLowerCase() == name) {
        return 'Name already used';
      }
    }
    return null;
  }

  // ---- Challenge ----

  // The friend is validated here and kept in the game settings; Results
  // sends them the played questions and score once the game ends.

  String get friendNickname => _friendNickname;

  void setFriendNickname(String value) {
    if (value == _friendNickname) return;
    _friendNickname = value;
    _notify();
  }

  /// Inline error for the friend field; null while it is still empty so the
  /// field is not red before the player types.
  String? get friendNicknameError => _friendNickname.trim().isEmpty
      ? null
      : Validators.nickname(_friendNickname);

  // ---- Validation and config ----

  /// Null when a game can start; otherwise the first problem, for the UI.
  ///
  /// Count and player-name rules come from [GameConfig.validationError];
  /// this only adds the screen's own checks (pack, friend nickname).
  String? get validationError {
    switch (mode) {
      case GameMode.customPack:
        final pack = _selectedPack;
        if (pack == null) return 'Pick a question pack to play.';
        if (pack.questions.length < GameConfig.minQuestions) {
          return '"${pack.title}" has only ${pack.questions.length} '
              '${pack.questions.length == 1 ? 'question' : 'questions'}. '
              'A pack needs at least ${GameConfig.minQuestions} to play.';
        }
      case GameMode.challenge:
        if (_friendNickname.trim().isEmpty) {
          return "Enter your friend's nickname.";
        }
        final error = Validators.nickname(_friendNickname);
        if (error != null) return error;
      case GameMode.solo:
      case GameMode.passAndPlay:
        break;
    }
    return buildConfig(_playerNames).validationError;
  }

  bool get canStart => validationError == null;

  /// Builds the game settings. [playerNames] (trimmed) are used in
  /// pass-and-play; the other modes have one player, [singlePlayerName].
  /// A challenge uses the default timer, as the friend does when playing
  /// it, so both get the same time per question.
  GameConfig buildConfig(List<String> playerNames) {
    final pack = _selectedPack;
    final category = _selectedCategory;
    final packMode = usesPacks && pack != null;
    return GameConfig(
      mode: mode,
      categoryId: usesPacks ? null : category?.id,
      categoryName: packMode ? pack.title : (category?.name ?? anyCategoryName),
      difficulty: effectiveDifficulty,
      questionCount: effectiveQuestionCount,
      playerNames: isPassAndPlay
          ? [for (final n in playerNames) n.trim()]
          : const [singlePlayerName],
      rules: isChallenge
          ? const ScoringRules()
          : ScoringRules(
              questionDuration: Duration(
                seconds: _gameplayPrefs.secondsPerQuestion,
              ),
            ),
      showCorrectAnswer: _gameplayPrefs.showCorrectAnswer,
      vibrateOnAnswer: _gameplayPrefs.vibrateOnAnswer,
      friendNickname: isChallenge ? _friendNickname.trim() : null,
    );
  }

  /// The selected pack's questions as game [Question]s (at most
  /// [effectiveQuestionCount]). Empty when no pack is selected.
  List<Question> buildPackQuestions() {
    final pack = _selectedPack;
    if (pack == null) return const [];
    return [
      for (final q in pack.questions.take(effectiveQuestionCount))
        q.toQuestion(category: pack.title, difficulty: effectiveDifficulty),
    ];
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
