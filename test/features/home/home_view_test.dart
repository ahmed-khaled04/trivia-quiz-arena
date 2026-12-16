import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/widgets/voice_command_button.dart';
import 'package:quiz_arena/data/mock/mock_auth_repository.dart';
import 'package:quiz_arena/data/mock/mock_quiz_repository.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/daily_challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/remote/api_exception.dart';
import 'package:quiz_arena/data/repositories/auth_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_repository.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/app_routes.dart';
import 'package:quiz_arena/features/home/views/home_view.dart';
import 'package:quiz_arena/features/leaderboard/views/profile_view.dart';
import 'package:quiz_arena/features/notifications/views/notifications_view.dart';
import 'package:quiz_arena/features/home/widgets/daily_challenge_card.dart';
import 'package:quiz_arena/features/home/widgets/game_mode_tile.dart';
import 'package:quiz_arena/features/home/widgets/home_header.dart';

import '../../helpers/test_app.dart';

/// Answers instantly; the daily challenge throws once [fail] is set.
class _SwitchableQuizRepository implements QuizRepository {
  bool fail = false;

  @override
  Future<DailyChallenge> getDailyChallenge() async {
    if (fail) throw const NoConnectionException();
    return DailyChallenge(
      date: DateTime(2026),
      categoryId: 9,
      category: 'General Knowledge',
      difficulty: Difficulty.easy,
      questionCount: 5,
    );
  }

  @override
  Future<List<Category>> getCategories() async => const [];

  @override
  Future<List<Question>> getQuestions({
    int? categoryId,
    Difficulty? difficulty,
    int amount = 10,
  }) async => const [];
}

Widget _home([QuizRepository? quizRepository]) => MultiProvider(
  providers: [
    Provider<AuthRepository>(create: (_) => MockAuthRepository()),
    Provider<QuizRepository>(
      create: (_) => quizRepository ?? MockQuizRepository(),
    ),
  ],
  child: MaterialApp(theme: AppTheme.light, home: const HomeView()),
);

void main() {
  for (final size in const [
    Size(360, 640),
    Size(390, 844),
    Size(800, 400),
    Size(1024, 768),
    Size(1600, 1000),
  ]) {
    testWidgets('shows the daily challenge and 4 game modes at $size', (
      tester,
    ) async {
      setWindowSize(tester, size);
      await tester.pumpWidget(_home());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byType(DailyChallengeCard), findsOneWidget);
      expect(find.text('Science & Nature'), findsOneWidget);
      expect(find.text('Hi, Guest 👋'), findsOneWidget);
      expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
      expect(find.byTooltip('Notifications').hitTestable(), findsOneWidget);
      expect(find.byType(GameModeTile, skipOffstage: false), findsNWidgets(4));
      for (final title in ['Solo', 'Pass & Play', 'Challenge', 'Custom Pack']) {
        expect(find.text(title, skipOffstage: false), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('keeps the loaded data across a rotation', (tester) async {
    setWindowSize(tester, const Size(360, 640));
    await tester.pumpWidget(_home());
    await tester.pumpAndSettle();

    setWindowSize(tester, const Size(640, 360));
    await tester.pump();

    // No reload spinner: the view-model survives the layout switch.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(DailyChallengeCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed refresh keeps the dashboard and shows a SnackBar', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final quiz = _SwitchableQuizRepository();
    await tester.pumpWidget(_home(quiz));
    await tester.pumpAndSettle();
    expect(find.text('General Knowledge'), findsOneWidget);

    quiz.fail = true;
    await tester.fling(
      find.byType(SingleChildScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('General Knowledge'), findsOneWidget);
    expect(find.byType(DailyChallengeCard), findsOneWidget);
    expect(find.text('Try again'), findsNothing);

    // The SnackBar gives the reason; Retry fails once more, then works.
    final reason = find.text(const NoConnectionException().message);
    expect(reason, findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(reason, findsOneWidget);

    quiz.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(DailyChallengeCard), findsOneWidget);
  });

  testWidgets('a failed first load shows the reason and can be retried', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final quiz = _SwitchableQuizRepository()..fail = true;
    await tester.pumpWidget(_home(quiz));
    await tester.pumpAndSettle();
    expect(find.text(const NoConnectionException().message), findsOneWidget);

    quiz.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyChallengeCard), findsOneWidget);
  });

  testWidgets('the bell opens Notifications and Back returns to Home', (
    tester,
  ) async {
    setWindowSize(tester, const Size(320, 640));
    final router = createAppRouter(initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      buildTestApp(await testSettingsRepository(), router: router),
    );
    await tester.pumpAndSettle();

    expect(
      router.namedLocation(AppRoutes.notificationsName),
      AppRoutes.notifications,
    );
    final bell = find.descendant(
      of: find.byType(HomeHeader),
      matching: find.byTooltip('Notifications'),
    );
    await tester.tap(bell.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsView), findsOneWidget);

    expect(find.text('New friend challenge'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Unread notification\b')),
      findsNWidgets(2),
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsView), findsNothing);
    expect(find.byType(HomeView), findsOneWidget);
    expect(bell.hitTestable(), findsOneWidget);
    expect(find.byType(VoiceCommandButton).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('voice sheet covers the shell and keeps Profile accessible', (
    tester,
  ) async {
    setWindowSize(tester, const Size(390, 844));
    final router = createAppRouter(initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    final settings = await testSettingsRepository();
    await settings.saveThemeMode(ThemeMode.dark);
    await tester.pumpWidget(buildTestApp(settings, router: router));
    await tester.pumpAndSettle();

    final mic = find.descendant(
      of: find.byType(HomeHeader),
      matching: find.byType(VoiceCommandButton),
    );
    await tester.tap(mic);
    await tester.pumpAndSettle();

    final listening = find.text('Listening…');
    expect(listening, findsOneWidget);
    expect(Theme.of(tester.element(listening)).brightness, Brightness.dark);
    final packsTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Packs'),
    );
    expect(packsTab.hitTestable(), findsNothing);

    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();
    expect(listening, findsNothing);
    expect(find.byType(HomeView), findsOneWidget);
    expect(packsTab.hitTestable(), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(HomeHeader),
        matching: find.byType(CircleAvatar),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ProfileView), findsOneWidget);
    expect(find.byType(VoiceCommandButton).hitTestable(), findsNothing);
  });
}
