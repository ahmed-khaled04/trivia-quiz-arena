import 'package:flutter/foundation.dart';

import '../../../data/models/question_pack.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/pack_repository.dart';

/// State of the pack editor: the pack being edited and its questions.
///
/// The title and description live in the page's text fields and are passed
/// to [save]; the questions are kept here because they are edited one by one.
///
/// Screen-scoped: PackEditView creates it and calls [load] once.
class PackEditorViewModel extends ChangeNotifier {
  PackEditorViewModel(
    this._packRepository,
    this._authRepository, {
    this.packId,
  });

  final PackRepository _packRepository;
  final AuthRepository _authRepository;

  /// Id of the pack to edit, or null when creating a new pack.
  final String? packId;

  QuestionPack? _original;
  List<PackQuestion> _questions = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _disposed = false;

  bool get isNew => packId == null;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  /// User-facing error from the last load or save, or null.
  String? get errorMessage => _errorMessage;

  /// The pack as it was loaded, or null for a new pack.
  QuestionPack? get original => _original;

  List<PackQuestion> get questions => List.unmodifiable(_questions);

  /// Loads the pack to edit. A new pack starts empty.
  Future<void> load() async {
    if (isNew) return;

    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final packs = await _packRepository.getMyPacks();
      final matches = packs.where((p) => p.id == packId);
      if (matches.isEmpty) {
        _errorMessage = 'This pack no longer exists.';
      } else {
        _original = matches.first;
        _questions = [..._original!.questions];
      }
    } catch (_) {
      _errorMessage = "Couldn't load the pack. Please try again.";
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  void addQuestion(PackQuestion question) {
    _questions.add(question);
    _notify();
  }

  void updateQuestion(int index, PackQuestion question) {
    _questions[index] = question;
    _notify();
  }

  void removeQuestion(int index) {
    _questions.removeAt(index);
    _notify();
  }

  /// Saves the pack with the given [title] and [description].
  /// Returns true when it was saved.
  Future<bool> save({
    required String title,
    required String description,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    _notify();

    final pack = QuestionPack(
      // An empty id tells the repository to create a new pack.
      id: _original?.id ?? '',
      title: title.trim(),
      description: description.trim(),
      authorName:
          _original?.authorName ??
          _authRepository.currentPlayer?.nickname ??
          'You',
      isShared: _original?.isShared ?? false,
      updatedAt: DateTime.now(),
      questions: _questions,
    );

    try {
      _original = await _packRepository.savePack(pack);
      return true;
    } catch (_) {
      _errorMessage = "Couldn't save the pack. Please try again.";
      return false;
    } finally {
      _isSaving = false;
      _notify();
    }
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
