import '../models/question_pack.dart';
import '../repositories/pack_repository.dart';
import 'mock_data.dart';
import 'mock_delay.dart';

/// In-memory [PackRepository]; changes last for the session.
class MockPackRepository implements PackRepository {
  final List<QuestionPack> _mine = [...MockData.myPacks];
  final List<QuestionPack> _shared = [...MockData.sharedPacks];

  @override
  Future<List<QuestionPack>> getMyPacks() async {
    await simulateNetworkDelay();
    return List.unmodifiable(_mine);
  }

  @override
  Future<List<QuestionPack>> getSharedPacks() async {
    await simulateNetworkDelay();
    return List.unmodifiable(_shared);
  }

  @override
  Future<QuestionPack> savePack(QuestionPack pack) async {
    await simulateNetworkDelay();
    final saved = pack.copyWith(
      id: pack.id.isEmpty ? MockData.newId('pack') : pack.id,
      updatedAt: DateTime.now(),
    );
    final index = _mine.indexWhere((p) => p.id == saved.id);
    if (index >= 0) {
      _mine[index] = saved;
    } else {
      _mine.insert(0, saved);
    }
    return saved;
  }

  @override
  Future<void> deletePack(String id) async {
    await simulateNetworkDelay();
    _mine.removeWhere((p) => p.id == id);
  }

  @override
  Future<QuestionPack> sharePack(String id) async {
    await simulateNetworkDelay();
    final index = _mine.indexWhere((p) => p.id == id);
    if (index < 0) throw Exception('Pack not found.');
    final shared = _mine[index].copyWith(isShared: true);
    _mine[index] = shared;
    return shared;
  }
}
