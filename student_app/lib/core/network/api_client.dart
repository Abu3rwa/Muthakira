import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/constants.dart';
import '../config/env.dart';
import '../errors/error_codes.dart';
import '../errors/failure.dart';
import '../storage/secure_token_store.dart';
import 'auth_interceptor.dart';
import 'error_interceptor.dart';
import 'logging_interceptor.dart';

/// Authenticated HTTP client. Tokens and refresh live in [AuthInterceptor];
/// every failure surfaces as a typed [AppFailure].
class ApiClient {
  ApiClient({
    required TokenStore tokens,
    required SessionExpiredCallback onSessionExpired,
    Dio? dio,
    Dio? refreshDio,
    HttpClientAdapter? adapter,
  }) : _tokens = tokens {
    _dio = dio ?? Dio();
    _dio.options = BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: Limits.requestTimeout,
      receiveTimeout: Limits.requestTimeout,
      sendTimeout: const Duration(minutes: 2),
      headers: <String, String>{'Accept': 'application/json'},
      validateStatus: (int? status) => status != null && status < 400,
    );
    final Dio refreshClient =
        refreshDio ??
        Dio(
          BaseOptions(
            baseUrl: Env.apiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 30),
            headers: <String, String>{'Accept': 'application/json'},
          ),
        );
    if (adapter != null) {
      _dio.httpClientAdapter = adapter;
      refreshClient.httpClientAdapter = adapter;
    }
    final AuthInterceptor auth = AuthInterceptor(
      tokens: tokens,
      refreshClient: refreshClient,
      onSessionExpired: onSessionExpired,
    );
    auth.client = _dio;
    _dio.interceptors.addAll(<Interceptor>[
      LoggingInterceptor(),
      auth,
      ErrorInterceptor(),
    ]);
  }

  final TokenStore _tokens;
  late final Dio _dio;

  TokenStore get tokens => _tokens;

  Future<void> restore() => _tokens.load();

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) => _request('GET', path, query: query, receiveTimeout: receiveTimeout);

  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? body,
    Duration? receiveTimeout,
  }) => _request('POST', path, body: body, receiveTimeout: receiveTimeout);

  Future<Map<String, dynamic>> patchJson(String path, {Object? body}) =>
      _request('PATCH', path, body: body);

  Future<Map<String, dynamic>> deleteJson(String path) =>
      _request('DELETE', path);

  Future<Map<String, dynamic>> upload(
    String path, {
    required FormData formData,
  }) => _request('POST', path, body: formData);

  /// Whole body, or one inclusive byte range when [start] is given. Used by
  /// offline downloads so an interrupted file resumes where it stopped.
  Future<Uint8List> getBytes(String path, {int start = 0, int? end}) async {
    try {
      final Response<List<int>> response = await _dio.get<List<int>>(
        path,
        options: Options(
          responseType: ResponseType.bytes,
          headers: start > 0 || end != null
              ? <String, Object>{
                  'Range': 'bytes=$start-${end == null ? '' : '$end'}',
                }
              : null,
        ),
      );
      return Uint8List.fromList(response.data ?? const <int>[]);
    } on DioException catch (error) {
      throw await _failureOf(error);
    }
  }

  /// Plain-text body. Activity HTML is served as `text/plain`, so it is never
  /// parsed as JSON and never executed by the HTTP client.
  Future<String> getText(
    String path, {
    Duration? receiveTimeout,
    Map<String, String>? headers,
  }) async {
    try {
      final Response<String> response = await _dio.get<String>(
        path,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: receiveTimeout,
          headers: <String, String>{'Accept': 'text/plain', ...?headers},
        ),
      );
      return response.data ?? '';
    } on DioException catch (error) {
      throw await _failureOf(error);
    }
  }

  /// Sends a body that was already encoded by the caller. Signed activity
  /// requests must hash the exact bytes they transmit, so the client never
  /// lets Dio re-serialise a map behind their back.
  Future<Map<String, dynamic>> requestJson(
    String method,
    String path, {
    String? rawBody,
    Map<String, String>? headers,
    Duration? receiveTimeout,
  }) async {
    try {
      final Response<dynamic> response = await _dio.request<dynamic>(
        path,
        data: rawBody,
        options: Options(
          method: method,
          contentType: rawBody == null ? null : 'application/json',
          receiveTimeout: receiveTimeout,
          headers: headers,
        ),
      );
      final Object? data = response.data;
      if (data is Map) return data.cast<String, dynamic>();
      return const <String, dynamic>{};
    } on DioException catch (error) {
      throw await _failureOf(error);
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) async {
    try {
      final Response<dynamic> response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          contentType: body is FormData ? 'multipart/form-data' : null,
          receiveTimeout: receiveTimeout,
        ),
      );
      final Object? data = response.data;
      if (data is Map) return data.cast<String, dynamic>();
      return const <String, dynamic>{};
    } on DioException catch (error) {
      throw await _failureOf(error);
    }
  }

  Future<AppFailure> _failureOf(DioException error) async {
    final Object? mapped = error.error;
    final AppFailure failure = mapped is AppFailure
        ? mapped
        : mapDioException(error);
    if (failure.code == ErrorCodes.accountBlocked) {
      await _tokens.clear();
    }
    return failure;
  }
}
