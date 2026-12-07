import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

/// Called when the server rejects the stored token.
typedef UnauthorizedHandler = Future<void> Function();

/// Thin wrapper over Dio: adds the bearer token, maps errors to
/// [ApiException] and reports expired sessions.
class ApiClient {
  ApiClient(
    this._dio, {
    required TokenStorage tokens,
    required UnauthorizedHandler onUnauthorized,
  }) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokens.read();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final hadToken = error.requestOptions.headers.containsKey(
            'Authorization',
          );
          if (error.response?.statusCode == 401 && hadToken) {
            await onUnauthorized();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path) =>
      _send(() => _dio.get<Map<String, dynamic>>(path));

  Future<Map<String, dynamic>> post(String path, [Object? body]) =>
      _send(() => _dio.post<Map<String, dynamic>>(path, data: body));

  Future<Map<String, dynamic>> delete(String path) =>
      _send(() => _dio.delete<Map<String, dynamic>>(path));

  Future<Map<String, dynamic>> _send(
    Future<Response<Map<String, dynamic>>> Function() call,
  ) async {
    try {
      final response = await call();
      return response.data ?? const {};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

/// Set by the auth layer so the client can end a dead session
/// without the network layer depending on auth.
final unauthorizedHandlerProvider = Provider<UnauthorizedHandler>(
  (ref) => () async {},
);

/// Generous on purpose: on Render's free plan the API sleeps when idle and
/// answers the first request only once it's up again, in up to a minute.
const _connectTimeout = Duration(seconds: 20);
const _receiveTimeout = Duration(seconds: 75);

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: _connectTimeout,
      receiveTimeout: _receiveTimeout,
      headers: {'Accept': 'application/json'},
    ),
  );
});

/// Nudges a sleeping server awake as the app opens, so it's likely up by the
/// time someone has typed their number. Fire and forget: failures don't
/// matter here.
void wakeServer() {
  final up = Uri.parse(Env.apiBaseUrl).resolve('/up');
  Dio(
    BaseOptions(
      connectTimeout: _connectTimeout,
      receiveTimeout: _receiveTimeout,
      responseType: ResponseType.plain,
    ),
  ).getUri<String>(up).then<void>((_) {}, onError: (Object _) {});
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    ref.watch(dioProvider),
    tokens: ref.watch(tokenStorageProvider),
    onUnauthorized: () => ref.read(unauthorizedHandlerProvider)(),
  );
});
