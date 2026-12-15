/// Build-time environments the app can run in.
enum AppEnvironment { dev, prod }

/// Immutable environment configuration (base URL, timeouts, headers, logging).
///
/// The environment is chosen at build/run time with `--dart-define`:
///
/// ```
/// flutter run --dart-define=ENV=prod
/// ```
///
/// When `ENV` is missing or unknown, [AppConfig.dev] is used. Screens and
/// view-models never hard-code these values; they read them from here (via the
/// provided [AppConfig]).
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.sendTimeout,
    required this.defaultHeaders,
    required this.enableLogging,
    required this.minRequestInterval,
  });

  /// Development: short timeouts and verbose network logging.
  static const dev = AppConfig(
    environment: AppEnvironment.dev,
    apiBaseUrl: 'https://opentdb.com',
    connectTimeout: Duration(seconds: 10),
    receiveTimeout: Duration(seconds: 15),
    sendTimeout: Duration(seconds: 10),
    defaultHeaders: {'Accept': 'application/json'},
    enableLogging: true,
    minRequestInterval: Duration(seconds: 5),
  );

  /// Production: more forgiving timeouts and no network logging.
  static const prod = AppConfig(
    environment: AppEnvironment.prod,
    apiBaseUrl: 'https://opentdb.com',
    connectTimeout: Duration(seconds: 15),
    receiveTimeout: Duration(seconds: 20),
    sendTimeout: Duration(seconds: 15),
    defaultHeaders: {'Accept': 'application/json'},
    enableLogging: false,
    minRequestInterval: Duration(seconds: 5),
  );

  /// Resolves a config from an environment [name] (case-insensitive, trimmed).
  /// `'prod'` gives [prod]; anything else, including empty, gives [dev].
  factory AppConfig.fromName(String name) {
    return name.trim().toLowerCase() == 'prod' ? prod : dev;
  }

  /// The config selected by `--dart-define=ENV=dev|prod` (default `dev`).
  static AppConfig get current => AppConfig.fromName(
    const String.fromEnvironment('ENV', defaultValue: 'dev'),
  );

  final AppEnvironment environment;

  /// Root URL of the Open Trivia Database API.
  final String apiBaseUrl;

  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;

  /// Headers sent with every API request.
  final Map<String, String> defaultHeaders;

  /// Whether network requests and responses should be logged.
  final bool enableLogging;

  /// Minimum time between two requests to the API. Open Trivia DB allows one
  /// request per 5 seconds per IP address.
  final Duration minRequestInterval;

  bool get isDev => environment == AppEnvironment.dev;
  bool get isProd => environment == AppEnvironment.prod;
}
