import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/settings/view_models/theme_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('theme choice is applied and saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repository = SharedPrefsSettingsRepository(prefs);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeViewModel(repository),
        child: const QuizArenaApp(),
      ),
    );

    // Starts on "system" when nothing is saved.
    expect(repository.loadThemeMode(), ThemeMode.system);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(repository.loadThemeMode(), ThemeMode.dark);
  });
}
