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
  Future<void> deletePack(String id) async {
    if (fail) throw Exception('offline');
  }

  @override
  Future<QuestionPack> sharePack(String id) async {
    if (fail) throw Exception('offline');
    return _pack(id, shared: true);
  }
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

  test('deletePack removes the pack from my packs', () async {
    final vm = PacksViewModel(_FakePackRepository());
    await vm.load();

    final ok = await vm.deletePack('a');

    expect(ok, isTrue);
    expect(vm.myPacks.map((p) => p.id), ['b']);
  });

  test('sharePack marks the pack as shared', () async {
    final vm = PacksViewModel(_FakePackRepository());
    await vm.load();

    final ok = await vm.sharePack('b');

    expect(ok, isTrue);
    expect(vm.myPacks.firstWhere((p) => p.id == 'b').isShared, isTrue);
    expect(vm.myPacks.firstWhere((p) => p.id == 'a').isShared, isFalse);
  });

  test('selectPack picks the pack shown in the details panel', () async {
    final vm = PacksViewModel(_FakePackRepository());
    await vm.load();
    expect(vm.selectedPack, isNull);

    vm.selectPack('b');
    expect(vm.selectedPack?.id, 'b');

    // Deleting the selected pack clears the selection.
    await vm.deletePack('b');
    expect(vm.selectedPack, isNull);
  });

  test('downloadPack copies a shared pack into my packs', () async {
    final vm = PacksViewModel(_FakePackRepository());
    await vm.load();

    final ok = await vm.downloadPack(vm.sharedPacks.first);

    expect(ok, isTrue);
    expect(vm.myPacks, hasLength(3));
    // The copy is a new, unshared pack at the top of the list.
    expect(vm.myPacks.first.title, 'Pack c');
    expect(vm.myPacks.first.isShared, isFalse);
  });

  test('a failed delete keeps the pack and returns false', () async {
    final repository = _FakePackRepository();
    final vm = PacksViewModel(repository);
    await vm.load();
    repository.fail = true;

    final ok = await vm.deletePack('a');

    expect(ok, isFalse);
    expect(vm.myPacks.map((p) => p.id), ['a', 'b']);
  });
}
