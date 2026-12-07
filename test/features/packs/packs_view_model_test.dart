import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/features/packs/view_models/packs_view_model.dart';

QuestionPack _pack(String id, {bool shared = false}) => QuestionPack(
  id: id,
  title: 'Pack $id',
  description: '',
  authorName: 'Tester',
  updatedAt: DateTime(2026),
  questions: const [],
  isShared: shared,
);

/// Answers instantly; throws when [fail] is set.
class _FakePackRepository implements PackRepository {
  bool fail = false;

  @override
  Future<List<QuestionPack>> getMyPacks() async {
    if (fail) throw Exception('offline');
    return [_pack('a'), _pack('b')];
  }

  @override
  Future<List<QuestionPack>> getSharedPacks() async {
    if (fail) throw Exception('offline');
    return [_pack('c', shared: true)];
  }

  @override
  Future<QuestionPack> savePack(QuestionPack pack) async => pack;

  @override
  Future<void> deletePack(String id) async {}

  @override
  Future<QuestionPack> sharePack(String id) async => _pack(id, shared: true);
}

void main() {
  test('load fills my packs and shared packs', () async {
    final vm = PacksViewModel(_FakePackRepository());

    await vm.load();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.myPacks.map((p) => p.id), ['a', 'b']);
    expect(vm.sharedPacks.map((p) => p.id), ['c']);
  });

  test('load shows an error message when the repository fails', () async {
    final repository = _FakePackRepository()..fail = true;
    final vm = PacksViewModel(repository);

    await vm.load();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNotNull);
    expect(vm.myPacks, isEmpty);
  });
}
