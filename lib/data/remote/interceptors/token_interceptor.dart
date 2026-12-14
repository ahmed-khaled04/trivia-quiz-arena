import 'package:dio/dio.dart';

import '../../repositories/settings_repository.dart';

/// Adds the Open Trivia DB session token to question requests.
///
/// With a token the API never repeats a question within a session, so games
/// do not show the same questions twice. The token is kept in memory and in
/// [SettingsRepository], so it survives app restarts.
///
/// This is a [QueuedInterceptor] so concurrent question requests wait their
/// turn: the first one fetches the token and the others reuse it. Request and
/// response handling run in separate queues, so token fetches are also shared
/// explicitly: at most one fetch is in flight at a time, and a request that
/// needs a token while a renewal is running waits for that same fetch instead
/// of starting another.
///
/// The token is requested with a separate [tokenClient] that must not have
/// this interceptor. Using the main client would re-enter this queued
/// interceptor from inside its own `onRequest` and deadlock.
///
/// If the token cannot be fetched or saved (network error, bad response code,
/// unexpected body), the request continues without a token. A token problem
/// never blocks a game.
///
/// **Renewal.** The API answers HTTP 200 with `response_code` 3 (token not
/// found, expired) or 4 (token empty, every question already served).
/// [onResponse] recovers and retries the question request once:
/// - code 3: a new token is fetched and saved over the old one (the old one is
///   cleared from memory and settings only if the fetch fails);
/// - code 4: the same token is reset with `command=reset`.
///
/// Each request remembers the token generation it was sent with. The
/// generation increases on every successful renewal or reset, so when several
/// concurrent requests all get 3 or 4, only the first one renews or resets;
/// the others see a newer generation and retry straight away with the current
/// token.
///
/// The retry goes through [_tokenClient], not the main client. This is a
/// [QueuedInterceptor], so `onResponse` calls are serialized: a retry through
/// the main client would have its response queued behind the response being
/// handled here, and both would wait for each other forever. The token client
/// has no [TokenInterceptor], so nothing re-enters this queue. Retries happen
/// at most once per request (marked in `extra`); if the retry again returns 3
/// or 4, that response is passed on.
///
/// If recovery fails (token fetch or reset fails), or the retry again returns
/// 3/4, that response passes on and error mapping turns it into a friendly
/// exception: 4 becomes `NoResultsException` (with a token the API answers 4
/// when the query has too few questions), 3 becomes `ServerException`. If the
/// retry request itself fails, the caller gets that [DioException].
///
/// Rate limit: a recovery adds up to two extra requests (token and retry), and
/// the API allows about one request per 5 seconds. The request spacing added
/// later must cover both clients.
class TokenInterceptor extends QueuedInterceptor {
  TokenInterceptor({required this._tokenClient, required this._settings});

  final Dio _tokenClient;
  final SettingsRepository _settings;
  String? _token;

  /// Increased on every successful renewal (code 3) or reset (code 4).
  int _generation = 0;

  /// The token fetch currently running, shared by all callers.
  Future<String?>? _inFlight;

  static const _retriedKey = '_tokenInterceptorRetried';
  static const _genKey = '_tokenInterceptorGen';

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
        if (current != null) {
          options.queryParameters['token'] = current;
          options.extra[_genKey] = _generation;
        }
      }
    } catch (_) {
      // Continue without a token rather than block the request.
    } finally {
      // Always pass the request on: the queue waits for this call, so a
      // missed call would stall every request behind this one.
      handler.next(options);
    }
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    Response<dynamic>? recovered;
    DioException? failure;
    try {
      recovered = await _recover(response);
    } on DioException catch (e) {
      failure = e;
    } catch (_) {
      // Fall through: the original response is passed on.
    } finally {
      // Exactly one handler call on every path: the queue waits for it.
      if (failure != null) {
        handler.reject(failure, true);
      } else {
        // `next`, not `resolve`: the response handler's `resolve` has no
        // callFollowing option and would skip later interceptors.
        handler.next(recovered ?? response);
      }
    }
  }

  /// Renews or resets the token and retries [response]'s request once.
  ///
  /// Returns the retry's response, or null if the original response should
  /// pass on. Throws only the [DioException] of the retry request itself.
  Future<Response<dynamic>?> _recover(Response<dynamic> response) async {
    final options = response.requestOptions;
    if (!_isQuestionRequest(options) || options.extra[_retriedKey] == true) {
      return null;
    }
    final sent = options.queryParameters['token'];
    final data = response.data;
    if (sent is! String || sent.isEmpty || data is! Map) return null;
    final code = data['response_code'];
    if (code != 3 && code != 4) return null;

    String? tokenToUse;
    try {
      if (options.extra[_genKey] != _generation && _token != null) {
        // Another response already renewed or reset the token.
        tokenToUse = _token;
      } else if (code == 3) {
        tokenToUse = await _fetchToken();
        if (tokenToUse == null) {
          _token = null;
          await _settings.saveApiToken(null);
        } else {
          _generation++;
        }
      } else if (await _resetToken(sent)) {
        tokenToUse = sent;
        _generation++;
      }
    } catch (_) {
      return null;
    }
    if (tokenToUse == null) return null;

    final retryOptions = options.copyWith(
      queryParameters: {...options.queryParameters, 'token': tokenToUse},
      extra: {...options.extra, _retriedKey: true},
    );
    return _tokenClient.fetch<dynamic>(retryOptions);
  }

  /// Resets [token] on the server; true only for `response_code` 0.
  Future<bool> _resetToken(String token) async {
    try {
      final response = await _tokenClient.get<dynamic>(
        '/api_token.php',
        queryParameters: {'command': 'reset', 'token': token},
      );
      final data = response.data;
      return data is Map && data['response_code'] == 0;
    } catch (_) {
      return false;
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
  ///
  /// Concurrent callers share one in-flight fetch.
  Future<String?> _fetchToken() =>
      _inFlight ??= _doFetch().whenComplete(() => _inFlight = null);

  Future<String?> _doFetch() async {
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
