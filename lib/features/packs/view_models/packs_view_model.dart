import 'package:flutter/foundation.dart';

import '../../../data/models/question_pack.dart';
import '../../../data/repositories/pack_repository.dart';

/// State of the Packs tab: the player's own packs and the shared packs.
///
/// Screen-scoped: PacksView creates it and calls [load] once.
class PacksViewModel extends ChangeNotifier {
  PacksViewModel(this._packRepository);

  final PackRepository _packRepository;

  bool _isLoading = false;
  String? _errorMessage;
  List<QuestionPack> _myPacks = const [];
  List<QuestionPack> _sharedPacks = const [];
  bool _disposed = false;

  bool get isLoading => _isLoading;

  /// User-facing error from the last load, or null when it succeeded.
  String? get errorMessage => _errorMessage;

  /// Packs created by the player.
  List<QuestionPack> get myPacks => _myPacks;

  /// Packs other players have shared.
  List<QuestionPack> get sharedPacks => _sharedPacks;

  String? _selectedPackId;

  /// The player's pack shown in the details panel on wide screens, or null.
  /// Becomes null by itself when that pack is deleted.
  QuestionPack? get selectedPack {
    for (final pack in _myPacks) {
      if (pack.id == _selectedPackId) return pack;
    }
    return null;
  }

  void selectPack(String id) {
    _selectedPackId = id;
    _notify();
  }

  /// Loads both lists at the same time.
  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final results = await Future.wait([
        _packRepository.getMyPacks(),
        _packRepository.getSharedPacks(),
      ]);
      _myPacks = results[0];
      _sharedPacks = results[1];
    } catch (_) {
      _errorMessage = "Couldn't load your packs. Please try again.";
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Deletes one of the player's packs. Returns true when it worked.
  Future<bool> deletePack(String id) async {
    try {
      await _packRepository.deletePack(id);
      _myPacks = [
        for (final pack in _myPacks)
          if (pack.id != id) pack,
      ];
      _notify();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Shares one of the player's packs with everyone. Returns true when it
  /// worked.
  Future<bool> sharePack(String id) async {
    try {
      final shared = await _packRepository.sharePack(id);
      _myPacks = [for (final pack in _myPacks) pack.id == id ? shared : pack];
      _notify();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Copies a shared pack into the player's own packs (saved on the phone
  /// under their id), so it can be played offline. Returns true when it
  /// worked.
  ///
  /// The copy's id comes from the shared pack's id, so downloading the same
  /// pack again replaces the old copy with the newest version instead of
  /// adding a second one.
  Future<bool> downloadPack(QuestionPack pack) async {
    try {
      final copy = await _packRepository.savePack(
        pack.copyWith(id: downloadedPackId(pack.id), isShared: false),
      );
      _myPacks = [
        copy,
        for (final myPack in _myPacks)
          if (myPack.id != copy.id) myPack,
      ];
      _notify();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Id of the downloaded copy of the shared pack [sharedId].
  static String downloadedPackId(String sharedId) => 'downloaded_$sharedId';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
