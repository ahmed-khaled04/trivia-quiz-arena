import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/features/game/view_models/gameplay_preferences_view_model.dart';

void main() {
  test('starts with the default preferences', () {
    final vm = GameplayPreferencesViewModel();

    expect(vm.prefs.secondsPerQuestion, 20);
    expect(vm.prefs.showCorrectAnswer, isTrue);
    expect(vm.prefs.vibrateOnAnswer, isTrue);
  });

  test('changes each preference and notifies', () {
    final vm = GameplayPreferencesViewModel();
    var notifications = 0;
    vm.addListener(() => notifications++);

    vm.setSecondsPerQuestion(10);
    vm.setShowCorrectAnswer(false);
    vm.setVibrateOnAnswer(false);

    expect(vm.prefs.secondsPerQuestion, 10);
    expect(vm.prefs.showCorrectAnswer, isFalse);
    expect(vm.prefs.vibrateOnAnswer, isFalse);
    expect(notifications, 3);
  });

  test('ignores a timer length that is not offered', () {
    final vm = GameplayPreferencesViewModel();

    vm.setSecondsPerQuestion(7);

    expect(vm.prefs.secondsPerQuestion, 20);
  });
}
