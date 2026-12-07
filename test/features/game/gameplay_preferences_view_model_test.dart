import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/gameplay_prefs.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/game/view_models/gameplay_preferences_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsRepository> _repository([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
}

void main() {
  test('starts with the default preferences', () async {
    final vm = GameplayPreferencesViewModel(await _repository());

    expect(vm.prefs.secondsPerQuestion, 20);
    expect(vm.prefs.showCorrectAnswer, isTrue);
    expect(vm.prefs.vibrateOnAnswer, isTrue);
  });

  test('changes are saved and loaded again', () async {
    final repository = await _repository();
    final vm = GameplayPreferencesViewModel(repository);
    var notifications = 0;
    vm.addListener(() => notifications++);

    vm.setSecondsPerQuestion(10);
    vm.setShowCorrectAnswer(false);
    vm.setVibrateOnAnswer(false);
    await pumpEventQueue();

    expect(notifications, 3);
    final saved = repository.loadGameplayPrefs();
    expect(saved.secondsPerQuestion, 10);
    expect(saved.showCorrectAnswer, isFalse);
    expect(saved.vibrateOnAnswer, isFalse);
    // A new page shows the saved choices.
    expect(
      GameplayPreferencesViewModel(repository).prefs.secondsPerQuestion,
      10,
    );
  });

  test('ignores a timer length that is not offered', () async {
    final vm = GameplayPreferencesViewModel(await _repository());

    vm.setSecondsPerQuestion(7);

    expect(vm.prefs.secondsPerQuestion, 20);
  });

  test(
    'a saved timer length that is not offered loads as the default',
    () async {
      final repository = await _repository({
        'gameplay_seconds_per_question': 7,
      });

      expect(
        repository.loadGameplayPrefs().secondsPerQuestion,
        const GameplayPrefs().secondsPerQuestion,
      );
    },
  );
}
