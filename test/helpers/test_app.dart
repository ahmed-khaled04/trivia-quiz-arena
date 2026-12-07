import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/data/mock/mock_auth_repository.dart';
import 'package:quiz_arena/data/mock/mock_challenge_repository.dart';
import 'package:quiz_arena/data/mock/mock_data.dart';
import 'package:quiz_arena/data/mock/mock_leaderboard_repository.dart';
import 'package:quiz_arena/data/mock/mock_pack_repository.dart';
import 'package:quiz_arena/data/mock/mock_player_stats_repository.dart';
import 'package:quiz_arena/data/mock/mock_quiz_repository.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/player_stats_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/auth/view_models/auth_view_model.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/notifications/view_models/notifications_view_model.dart';
import 'package:quiz_arena/features/settings/view_models/settings_view_model.dart';
import 'package:quiz_arena/features/settings/view_models/theme_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fresh settings repository backed by empty in-memory preferences.
Future<SettingsRepository> testSettingsRepository() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
}

/// The full app with the same provider tree as `main.dart` (mock
/// repositories plus the app-wide view-models), since tests do not run
/// `main()`. [createAuthViewModel] lets a test inject an instrumented
/// AuthViewModel subclass; [createGameViewModel] lets a test inject a
/// GameViewModel with a controllable clock or fake repositories.
Widget buildTestApp(
  SettingsRepository settings, {
  GoRouter? router,
  AuthRepository? authRepository,
  AuthViewModel Function(AuthRepository repository)? createAuthViewModel,
  GameViewModel Function(BuildContext context)? createGameViewModel,
}) {
  return MultiProvider(
    providers: [
      Provider<SettingsRepository>.value(value: settings),
      Provider<AuthRepository>(
        create: (_) => authRepository ?? MockAuthRepository(),
      ),
      Provider<QuizRepository>(create: (_) => MockQuizRepository()),
      Provider<LeaderboardRepository>(
        create: (_) => MockLeaderboardRepository(),
      ),
      Provider<ChallengeRepository>(create: (_) => MockChallengeRepository()),
      Provider<PackRepository>(create: (_) => MockPackRepository()),
      Provider<PlayerStatsRepository>(
        create: (_) => MockPlayerStatsRepository(),
      ),
      ChangeNotifierProvider(create: (_) => ThemeViewModel(settings)),
      ChangeNotifierProvider(create: (_) => SettingsViewModel(settings)),
      ChangeNotifierProvider(
        create: (_) => NotificationsViewModel(MockData.notifications),
      ),
      ChangeNotifierProvider(
        create: (ctx) => (createAuthViewModel ?? AuthViewModel.new)(
          ctx.read<AuthRepository>(),
        ),
      ),
      ChangeNotifierProvider(
        create:
            createGameViewModel ??
            (ctx) => GameViewModel(
              quizRepository: ctx.read<QuizRepository>(),
              statsRepository: ctx.read<PlayerStatsRepository>(),
            ),
      ),
    ],
    child: QuizArenaApp(router: router),
  );
}

/// Sets the test window size (logical pixels) and restores it afterwards.
void setWindowSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}
