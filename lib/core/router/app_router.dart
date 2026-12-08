import 'package:go_router/go_router.dart';

import '../../data/models/game_mode.dart';
import '../game/game_config.dart';
import '../../features/auth/views/change_password_view.dart';
import '../../features/auth/views/edit_profile_view.dart';
import '../../features/auth/views/forgot_password_view.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_view.dart';
import '../../features/auth/views/splash_view.dart';
import '../../features/auth/views/upgrade_account_view.dart';
import '../../features/game/views/game_view.dart';
import '../../features/game/views/gameplay_preferences_view.dart';
import '../../features/game_setup/views/game_setup_view.dart';
import '../../features/game_setup/views/how_to_play_view.dart';
import '../../features/home/views/home_view.dart';
import '../../data/models/challenge.dart';
import '../../features/leaderboard/views/challenge_details_view.dart';
import '../../features/leaderboard/views/achievements_view.dart';
import '../../features/leaderboard/views/leaderboard_view.dart';
import '../../features/leaderboard/views/profile_view.dart';
import '../../features/notifications/views/notifications_view.dart';
import '../../features/onboarding/views/onboarding_view.dart';
import '../../data/models/question_pack.dart';
import '../../features/packs/views/pack_edit_view.dart';
import '../../features/packs/views/pack_preview_view.dart';
import '../../features/packs/views/packs_view.dart';
import '../../data/models/answer_record.dart';
import '../../features/results/views/match_details_view.dart';
import '../../features/results/views/mistakes_review_view.dart';
import '../../features/results/views/results_view.dart';
import '../../features/settings/views/about_view.dart';
import '../../features/settings/views/settings_view.dart';
import 'app_routes.dart';
import 'app_shell.dart';

/// Builds the app's [GoRouter].
///
/// Call it ONCE (the root widget keeps the instance in its State) so that
/// rebuilds caused by rotation or theme changes never reset navigation.
GoRouter createAppRouter({String initialLocation = AppRoutes.splash}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) =>
        state.uri.path == '/' ? AppRoutes.splash : null,
    routes: [
      // Full-screen routes, shown above the shell (no bottom bar / rail).
      GoRoute(
        path: AppRoutes.splash,
        name: AppRoutes.splashName,
        builder: (context, state) => const SplashView(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: AppRoutes.onboardingName,
        builder: (context, state) => const OnboardingView(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: AppRoutes.loginName,
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: AppRoutes.registerName,
        builder: (context, state) => const RegisterView(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: AppRoutes.forgotPasswordName,
        builder: (context, state) => const ForgotPasswordView(),
      ),
      GoRoute(
        path: AppRoutes.setup,
        name: AppRoutes.setupName,
        builder: (context, state) => GameSetupView(
          mode: GameMode.fromName(
            state.uri.queryParameters[AppRoutes.modeParam],
          ),
          // "Play again" passes the previous GameConfig; it is lost on a web
          // refresh, and setup then shows its defaults.
          initialConfig: switch (state.extra) {
            final GameConfig config => config,
            _ => null,
          },
        ),
        routes: [
          GoRoute(
            path: 'how-to-play',
            name: AppRoutes.howToPlayName,
            builder: (context, state) => const HowToPlayView(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.game,
        name: AppRoutes.gameName,
        builder: (context, state) => const GameView(),
      ),
      GoRoute(
        path: AppRoutes.results,
        name: AppRoutes.resultsName,
        builder: (context, state) => const ResultsView(),
        routes: [
          // The player's answers are passed as the route's `extra`; they
          // are lost on a web refresh, and the page then shows no mistakes.
          GoRoute(
            path: 'mistakes',
            name: AppRoutes.mistakesReviewName,
            builder: (context, state) => MistakesReviewView(
              answers: switch (state.extra) {
                final List<AnswerRecord> answers => answers,
                _ => null,
              },
            ),
          ),
        ],
      ),
      // Listed before the shell so /packs/edit opens full-screen.
      GoRoute(
        path: AppRoutes.packEdit,
        name: AppRoutes.packEditName,
        builder: (context, state) => PackEditView(
          packId: state.uri.queryParameters[AppRoutes.packIdParam],
        ),
      ),
      // The shared pack is passed as the route's `extra`; it is lost on a
      // web refresh, and the page then shows "Pack not available".
      GoRoute(
        path: AppRoutes.packPreview,
        name: AppRoutes.packPreviewName,
        builder: (context, state) => PackPreviewView(
          pack: switch (state.extra) {
            final QuestionPack pack => pack,
            _ => null,
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: AppRoutes.settingsName,
        builder: (context, state) => const SettingsView(),
        routes: [
          GoRoute(
            path: 'about',
            name: AppRoutes.aboutName,
            builder: (context, state) => const AboutView(),
          ),
          GoRoute(
            path: 'gameplay',
            name: AppRoutes.gameplayPreferencesName,
            builder: (context, state) => const GameplayPreferencesView(),
          ),
          GoRoute(
            path: 'edit-profile',
            name: AppRoutes.editProfileName,
            builder: (context, state) => const EditProfileView(),
          ),
          GoRoute(
            path: 'change-password',
            name: AppRoutes.changePasswordName,
            builder: (context, state) => const ChangePasswordView(),
          ),
          GoRoute(
            path: 'upgrade-account',
            name: AppRoutes.upgradeAccountName,
            builder: (context, state) => const UpgradeAccountView(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: AppRoutes.notificationsName,
        builder: (context, state) => const NotificationsView(),
      ),
      // Opened from Profile (M4 adds the link in the profile header).
      GoRoute(
        path: AppRoutes.achievements,
        name: AppRoutes.achievementsName,
        builder: (context, state) => const AchievementsView(),
      ),
      // The challenge is passed as the route's `extra`; it is lost on a web
      // refresh, and the page then shows "Challenge not available".
      GoRoute(
        path: AppRoutes.challengeDetails,
        name: AppRoutes.challengeDetailsName,
        builder: (context, state) => ChallengeDetailsView(
          challenge: switch (state.extra) {
            final Challenge challenge => challenge,
            _ => null,
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.matchDetails,
        name: AppRoutes.matchDetailsName,
        builder: (context, state) => MatchDetailsView(
          matchId: state.pathParameters[AppRoutes.matchIdParam]!,
        ),
      ),

      // Main shell: one branch (own navigation stack) per tab.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: AppRoutes.homeName,
                builder: (context, state) => const HomeView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.leaderboard,
                name: AppRoutes.leaderboardName,
                builder: (context, state) => const LeaderboardView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.packs,
                name: AppRoutes.packsName,
                builder: (context, state) => const PacksView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: AppRoutes.profileName,
                builder: (context, state) => const ProfileView(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
