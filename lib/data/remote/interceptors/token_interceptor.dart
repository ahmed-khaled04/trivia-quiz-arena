import 'package:dio/dio.dart';

import '../../repositories/settings_repository.dart';

/// Adds the Open Trivia DB session token to question requests.
///
/// With a token the API never repeats a question within a session, so games
/// do not show the same questions twice. The token is kept in memory and in
/// [SettingsRepository], so it survives app restarts.
///
/// This is a [QueuedInterceptor] so concurrent question requests wait their
/// turn: the first one fetches the token and the others reuse it, giving a
/// single token fetch.
///
/// The token is requested with a separate [tokenClient] that must not have
/// this interceptor. Using the main client would re-enter this queued
/// interceptor from inside its own `onRequest` and deadlock.
///
/// If the token cannot be fetched or saved (network error, bad response code,
/// unexpected body), the request continues without a token. A token problem
/// never blocks a game.
class TokenInterceptor extends QueuedInterceptor {
  TokenInterceptor({required this._tokenClient, required this._settings});

  final Dio _tokenClient;
  final SettingsRepository _settings;
  String? _token;

  /// The session token currently held in memory, or null if there is none.
  String? get token => _token;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      if (_isQuestionRequest(options)) {
        final current = await _ensureToken();
        if (current != null) options.queryParameters['token'] = current;
      }
    } catch (_) {
      // Continue without a token rather than block the request.
    } finally {
      // Always pass the request on: the queue waits for this call, so a
      // missed call would stall every request behind this one.
      handler.next(options);
    }
  }

  /// True for the question endpoint only, not `api_token.php`/`api_category.php`.
  static bool _isQuestionRequest(RequestOptions options) {
    final path = options.uri.path;
    return path == 'api.php' || path.endsWith('/api.php');
  }

  /// Returns the in-memory, saved or freshly fetched token, or null on failure.
  Future<String?> _ensureToken() async {
    final existing = _token ?? _settings.loadApiToken();
    if (existing != null && existing.isNotEmpty) {
      return _token = existing;
    }
    return _fetchToken();
  }

  /// Requests a new token and stores it; returns null if anything goes wrong.
  Future<String?> _fetchToken() async {
    try {
      final response = await _tokenClient.get<dynamic>(
        '/api_token.php',
        queryParameters: {'command': 'request'},
      );
      final data = response.data;
      if (data is! Map || data['response_code'] != 0) return null;
      final fresh = data['token'];
      if (fresh is! String || fresh.isEmpty) return null;
      await _settings.saveApiToken(fresh);
      _token = fresh;
      return fresh;
    } catch (_) {
      // Continue without a token rather than block the request.
      return null;
    }
  }
}
