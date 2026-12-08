import '../../data/models/game_mode.dart';

/// Route paths and names used with go_router.
///
/// Navigate with `context.go(AppRoutes.home)` or
/// `context.goNamed(AppRoutes.homeName)`.
abstract final class AppRoutes {
  // Full-screen routes (outside the bottom-nav shell).
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const setup = '/setup';
  static const howToPlay = '$setup/how-to-play';
  static const game = '/game';
  static const results = '/results';
  static const mistakesReview = '$results/mistakes';
  static const packEdit = '/packs/edit';
  static const packPreview = '/packs/preview';
  static const settings = '/settings';
  static const about = '$settings/about';
  static const gameplayPreferences = '$settings/gameplay';
  static const editProfile = '$settings/edit-profile';
  static const changePassword = '$settings/change-password';
  static const upgradeAccount = '$settings/upgrade-account';
  static const notifications = '/notifications';
  static const achievements = '/achievements';
  static const challengeDetails = '/challenge';
  static const matchDetails = '/match/:$matchIdParam';

  // Shell tabs.
  static const home = '/home';
  static const leaderboard = '/leaderboard';
  static const packs = '/packs';
  static const profile = '/profile';

  // Route names.
  static const splashName = 'splash';
  static const onboardingName = 'onboarding';
  static const loginName = 'login';
  static const registerName = 'register';
  static const forgotPasswordName = 'forgotPassword';
  static const setupName = 'setup';
  static const howToPlayName = 'howToPlay';
  static const gameName = 'game';
  static const resultsName = 'results';
  static const mistakesReviewName = 'mistakesReview';
  static const packEditName = 'packEdit';
  static const packPreviewName = 'packPreview';
  static const settingsName = 'settings';
  static const aboutName = 'about';
  static const gameplayPreferencesName = 'gameplayPreferences';
  static const editProfileName = 'editProfile';
  static const changePasswordName = 'changePassword';
  static const upgradeAccountName = 'upgradeAccount';
  static const notificationsName = 'notifications';
  static const achievementsName = 'achievements';
  static const challengeDetailsName = 'challengeDetails';
  static const matchDetailsName = 'matchDetails';
  static const homeName = 'home';
  static const leaderboardName = 'leaderboard';
  static const packsName = 'packs';
  static const profileName = 'profile';

  /// Query parameter keys.
  static const modeParam = 'mode';
  static const packIdParam = 'id';

  /// Path parameter of [matchDetails].
  static const matchIdParam = 'matchId';

  /// `/setup?mode=<GameMode.name>`, e.g. `/setup?mode=passAndPlay`.
  static String setupFor(GameMode mode) =>
      Uri(path: setup, queryParameters: {modeParam: mode.name}).toString();

  /// `/match/<matchId>`: one past match from the player's history.
  static String matchDetailsFor(String matchId) =>
      '/match/${Uri.encodeComponent(matchId)}';

  /// `/packs/edit` for a new pack, `/packs/edit?id=<packId>` to edit one.
  static String packEditFor([String? packId]) => Uri(
    path: packEdit,
    queryParameters: packId == null ? null : {packIdParam: packId},
  ).toString();
}
