import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'data/local/app_database.dart';
import 'data/local/category_dao.dart';
import 'data/local/database_key.dart';
import 'data/local/database_lifecycle.dart';
import 'data/local/match_dao.dart';
import 'data/local/pack_dao.dart';
import 'data/local/player_dao.dart';
import 'data/local/question_cache_dao.dart';
import 'data/mock/mock_data.dart';
import 'data/remote/api_client.dart';
import 'data/remote/interceptors/error_mapping_interceptor.dart';
import 'data/remote/interceptors/retry_interceptor.dart';
import 'data/remote/interceptors/token_interceptor.dart';
import 'data/remote/player_profile_store.dart';
import 'data/remote/rate_limiter.dart';
import 'data/remote/shared_pack_store.dart';
import 'data/remote/trivia_api.dart';
import 'data/repositories/api_quiz_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/challenge_repository.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/firestore_challenge_repository.dart';
import 'data/repositories/firestore_leaderboard_repository.dart';
import 'data/repositories/leaderboard_repository.dart';
import 'data/repositories/pack_repository.dart';
import 'data/repositories/player_stats_repository.dart';
import 'data/repositories/quiz_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/sqlite_pack_repository.dart';
import 'data/repositories/sqlite_player_stats_repository.dart';
import 'data/sync/connectivity_service.dart';
import 'data/sync/score_uploader.dart';
import 'data/sync/sync_service.dart';
import 'features/auth/view_models/auth_view_model.dart';
import 'features/game/view_models/game_view_model.dart';
import 'features/notifications/view_models/notifications_view_model.dart';
import 'features/settings/view_models/settings_view_model.dart';
import 'features/settings/view_models/theme_view_model.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Needed before using plugins (Firebase, shared_preferences) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Must finish before any Firebase service (sign-in, Firestore) is used.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final prefs = await SharedPreferences.getInstance();
  final settingsRepository = SharedPrefsSettingsRepository(prefs);

  // Chosen with --dart-define=ENV=dev|prod (defaults to dev).
  final appConfig = AppConfig.current;

  // One limiter for both clients: the API counts every request per IP.
  final rateLimiter = RateLimiter(minInterval: appConfig.minRequestInterval);

  // Separate client for session-token requests (see TokenInterceptor).
  final tokenClient = createDio(appConfig, rateLimiter: rateLimiter);

  runApp(
    MultiProvider(
      providers: [
        // Environment config; the Dio client below reads it.
        Provider<AppConfig>.value(value: appConfig),

        // The one shared Dio client. Only repositories/data sources read it,
        // never screens or view-models.
        Provider<Dio>(
          create: (_) {
            // Late: the retry interceptor needs the client it is part of.
            late final Dio dio;
            dio = createDio(
              appConfig,
              rateLimiter: rateLimiter,
              // Order matters: token first, then retry, then error mapping.
              // Retry sits before error mapping so it sees raw transport and
              // HTTP errors, and also the response_code errors that mapping
              // rejects (Dio runs every onError in list order).
              interceptors: [
                TokenInterceptor(
                  tokenClient: tokenClient,
                  settings: settingsRepository,
                ),
                RetryInterceptor(client: () => dio),
                ErrorMappingInterceptor(),
              ],
            );
            return dio;
          },
          dispose: (_, dio) {
            dio.close();
            tokenClient.close();
          },
        ),

        Provider<AppDatabase>(create: (_) => AppDatabase(DatabaseKey())),
        Provider<DatabaseLifecycle>(
          lazy: false,
          create: (context) => DatabaseLifecycle(context.read<AppDatabase>()),
          dispose: (_, lifecycle) => lifecycle.dispose(),
        ),
        ChangeNotifierProvider<ConnectivityService>(
          lazy: false,
          create: (_) => ConnectivityService(),
        ),
        Provider<CategoryDao>(
          create: (context) => CategoryDao(context.read<AppDatabase>()),
        ),
        Provider<QuestionCacheDao>(
          create: (context) => QuestionCacheDao(context.read<AppDatabase>()),
        ),
        Provider<PackDao>(
          create: (context) => PackDao(context.read<AppDatabase>()),
        ),
        Provider<PlayerDao>(
          create: (context) => PlayerDao(context.read<AppDatabase>()),
        ),
        Provider<MatchDao>(
          create: (context) => MatchDao(context.read<AppDatabase>()),
        ),

        // Open Trivia DB data source on the shared Dio client.
        Provider<TriviaApi>(
          create: (context) => TriviaApi(context.read<Dio>()),
        ),

        // Repositories are registered by their abstract type, so view-models
        // only depend on the interface. MS1 uses mocks; MS2 swaps in the real
        // implementations here without touching any view or view-model.
        Provider<SettingsRepository>.value(value: settingsRepository),
        Provider<AuthRepository>(
          create: (context) => FirebaseAuthRepository(
            FirebaseAuth.instance,
            PlayerProfileStore(FirebaseFirestore.instance),
            context.read<PlayerDao>(),
          ),
        ),
        Provider<QuizRepository>(
          create: (context) => ApiQuizRepository(
            api: context.read<TriviaApi>(),
            categoryDao: context.read<CategoryDao>(),
            questionDao: context.read<QuestionCacheDao>(),
            connectivity: context.read<ConnectivityService>(),
          ),
        ),
        Provider<LeaderboardRepository>(
          create: (context) => FirestoreLeaderboardRepository(
            FirebaseFirestore.instance,
            auth: context.read<AuthRepository>(),
          ),
        ),
        Provider<ChallengeRepository>(
          create: (context) => FirestoreChallengeRepository(
            FirebaseFirestore.instance,
            auth: context.read<AuthRepository>(),
          ),
        ),
        Provider<PackRepository>(
          create: (context) => SqlitePackRepository(
            context.read<PackDao>(),
            context.read<AuthRepository>(),
            SharedPackStore(FirebaseFirestore.instance),
          ),
        ),

        // App-wide view-models.
        ChangeNotifierProvider(
          create: (_) => ThemeViewModel(settingsRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsViewModel(settingsRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationsViewModel(MockData.notifications),
        ),
        ChangeNotifierProvider(
          create: (ctx) => AuthViewModel(ctx.read<AuthRepository>()),
        ),
        // Before SyncService: it reads the uploader when it is created.
        Provider<PendingScoreUploader>(
          create: (context) => FirestoreScoreUploader(
            FirebaseFirestore.instance,
            currentUid: () => FirebaseAuth.instance.currentUser?.uid,
            auth: context.read<AuthRepository>(),
          ),
        ),
        Provider<SyncService>(
          lazy: false,
          create: (context) {
            final auth = context.read<AuthViewModel>();
            return SyncService(
              database: context.read<AppDatabase>(),
              connectivity: context.read<ConnectivityService>(),
              authChanges: auth,
              authenticatedPlayerId: () {
                final player = auth.currentPlayer;
                if (player == null ||
                    player.isGuest ||
                    auth.pendingAction == AuthAction.signOut) {
                  return null;
                }
                return player.id;
              },
              uploader: context.read<PendingScoreUploader?>(),
            );
          },
          dispose: (_, service) => service.dispose(),
        ),
        // After SyncService: saving a match asks it to upload the score.
        Provider<PlayerStatsRepository>(
          create: (context) => SqlitePlayerStatsRepository(
            context.read<MatchDao>(),
            context.read<AuthRepository>(),
            context.read<SyncService>(),
          ),
        ),
        // App-wide so the running game and its countdown survive rotation
        // and navigation (setup -> game -> results).
        ChangeNotifierProvider(
          create: (ctx) => GameViewModel(
            quizRepository: ctx.read<QuizRepository>(),
            statsRepository: ctx.read<PlayerStatsRepository>(),
          ),
        ),
      ],
      child: const QuizArenaApp(),
    ),
  );
}
