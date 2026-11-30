import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'token_storage.dart';

/// Dio [Interceptor] that attaches a Bearer token to every outgoing request
/// and clears stored tokens on 401 responses.
class AuthInterceptor extends Interceptor {
  final TokenStorage _tokenStorage;

  AuthInterceptor(this._tokenStorage);

  // ---------------------------------------------------------------------------
  // Request – attach Bearer token
  // ---------------------------------------------------------------------------

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    if (kDebugMode) {
      debugPrint(
        '[API → ${options.method}] ${options.uri}'
        '${options.data != null ? '\n    body: ${options.data}' : ''}',
      );
    }

    handler.next(options);
  }

  // ---------------------------------------------------------------------------
  // Response – debug logging
  // ---------------------------------------------------------------------------

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[API ← ${response.statusCode}] ${response.requestOptions.uri}',
      );
    }
    handler.next(response);
  }

  // ---------------------------------------------------------------------------
  // Error – handle 401 Unauthorized
  // ---------------------------------------------------------------------------

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      if (kDebugMode) {
        debugPrint('[API 401] Clearing stored tokens.');
      }
      await _tokenStorage.clearTokens();
    }

    if (kDebugMode) {
      debugPrint(
        '[API ERR ${err.response?.statusCode ?? 'N/A'}] '
        '${err.requestOptions.uri} – ${err.message}',
      );
    }

    handler.next(err);
  }
}
