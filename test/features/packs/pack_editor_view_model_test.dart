import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/mock/mock_auth_repository.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/features/packs/view_models/pack_editor_view_model.dart';

PackQuestion _question(String id) => PackQuestion(
  id: id,
  text: 'Question $id',
  options: const ['A', 'B', 'C', 'D'],
  correctIndex: 0,
);

/// Keeps one pack in memory and remembers the last saved pack.
class _FakePackRepository implements PackRepository {
  QuestionPack? saved;

  final _pack = QuestionPack(
    id: 'p1',
    title: 'My pack',
    description: 'Old description',
    authorName: 'Tester',
    updatedAt: DateTime(2026),
    questions: [_question('q1'), _question('q2')],
  );

  @override
  Future<List<QuestionPack>> getMyPacks() async => [_pack];

  @override
  Future<List<QuestionPack>> getSharedPacks() async => const [];

  @override
  Future<QuestionPack> savePack(QuestionPack pack) async {
    saved = pack.copyWith(id: pack.id.isEmpty ? 'new-id' : pack.id);
    return saved!;
  }

  @override
  Future<void> deletePack(String id) async {}

  @override
  Future<QuestionPack> sharePack(String id) async => _pack;
}

void main() {
  test('a new pack starts empty', () async {
    final vm = PackEditorViewModel(_FakePackRepository(), MockAuthRepository());

    await vm.load();

    expect(vm.isNew, isTrue);
    expect(vm.original, isNull);
    expect(vm.questions, isEmpty);
  });

  test('editing loads the pack and its questions', () async {
    final vm = PackEditorViewModel(
      _FakePackRepository(),
      MockAuthRepository(),
      packId: 'p1',
    );

    await vm.load();

    expect(vm.original?.title, 'My pack');
    expect(vm.questions.map((q) => q.id), ['q1', 'q2']);
  });

  test('a missing pack shows an error', () async {
    final vm = PackEditorViewModel(
      _FakePackRepository(),
      MockAuthRepository(),
      packId: 'missing',
    );

    await vm.load();

    expect(vm.original, isNull);
    expect(vm.errorMessage, isNotNull);
  });

  test('add, update and remove change the question list', () async {
    final vm = PackEditorViewModel(_FakePackRepository(), MockAuthRepository());

    vm.addQuestion(_question('a'));
    vm.addQuestion(_question('b'));
    vm.updateQuestion(0, _question('c'));
    vm.removeQuestion(1);

    expect(vm.questions.map((q) => q.id), ['c']);
  });

  test('save trims the text and keeps the questions', () async {
    final repository = _FakePackRepository();
    final vm = PackEditorViewModel(
      repository,
      MockAuthRepository(),
      packId: 'p1',
    );
    await vm.load();
    vm.removeQuestion(0);

    final ok = await vm.save(title: '  New title ', description: ' Hi ');

    expect(ok, isTrue);
    expect(repository.saved?.id, 'p1');
    expect(repository.saved?.title, 'New title');
    expect(repository.saved?.description, 'Hi');
    expect(repository.saved?.questions.map((q) => q.id), ['q2']);
  });
}
