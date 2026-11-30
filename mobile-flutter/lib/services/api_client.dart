import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import 'auth_interceptor.dart';
import 'token_storage.dart';

// =============================================================================
// Custom exception
// =============================================================================

/// Wrapper around [DioException] for clean, domain-level error propagation.
class ApiException implements Exception {
  /// HTTP status code (may be `null` for connection errors).
  final int? statusCode;

  /// Human-readable message.
  final String message;

  /// Original [DioException] for callers that need low-level details.
  final DioException? originalError;

  ApiException({
    this.statusCode,
    required this.message,
    this.originalError,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';
}

// =============================================================================
// API Client
// =============================================================================

/// Production-ready REST API client for the YoUnMe backend.
///
/// Uses [Dio] under the hood with:
/// - Automatic Bearer-token injection via [AuthInterceptor]
/// - 30-second connect & receive timeouts
/// - Debug-mode logging
/// - Consistent [ApiException] error handling
class ApiClient {
  late final Dio _dio;
  late final TokenStorage _tokenStorage;

  ApiClient({
    String? baseUrl,
    TokenStorage? tokenStorage,
  }) {
    _tokenStorage = tokenStorage ?? TokenStorage();

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? EnvConfig().apiBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Auth interceptor – attaches token & handles 401
    _dio.interceptors.add(AuthInterceptor(_tokenStorage));

    // Logging interceptor (debug builds only)
    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          logPrint: (o) => debugPrint(o.toString()),
        ),
      );
    }
  }

  // ===========================================================================
  // Auth endpoints
  // ===========================================================================

  /// Sign in with email + password.
  /// Returns `{ access_token, user, session }`.
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    return _post('/v1/auth/signin', data: {
      'email': email,
      'password': password,
    });
  }

  /// Request a one-time password.
  Future<Map<String, dynamic>> sendOtp({
    required String type,
    required String identifier,
  }) async {
    return _post('/v1/auth/otp/send', data: {
      'type': type,
      'identifier': identifier,
    });
  }

  /// Verify a one-time password.
  Future<Map<String, dynamic>> verifyOtp({
    required String type,
    required String identifier,
    required String token,
  }) async {
    return _post('/v1/auth/otp/verify', data: {
      'type': type,
      'identifier': identifier,
      'token': token,
    });
  }

  /// Sign in with Google (Firebase id_token).
  Future<Map<String, dynamic>> signInWithGoogle({
    required String idToken,
  }) async {
    return _post('/v1/auth/google', data: {
      'id_token': idToken,
    });
  }

  /// Sign in with Apple.
  Future<Map<String, dynamic>> signInWithApple({
    required String idToken,
    String? nonce,
  }) async {
    return _post('/v1/auth/apple', data: {
      'id_token': idToken,
      if (nonce != null) 'nonce': nonce,
    });
  }

  /// Initiate forgot-password flow.
  Future<Map<String, dynamic>> forgotPassword({
    required String identifier,
  }) async {
    return _post('/v1/auth/forgot-password', data: {
      'identifier': identifier,
    });
  }

  /// Reset password with token from email/SMS.
  Future<Map<String, dynamic>> resetPassword({
    required String identifier,
    required String token,
    required String newPassword,
  }) async {
    return _post('/v1/auth/reset-password', data: {
      'identifier': identifier,
      'token': token,
      'newPassword': newPassword,
    });
  }

  // ===========================================================================
  // Profile endpoints
  // ===========================================================================

  /// Fetch the authenticated user's full profile.
  Future<Map<String, dynamic>> getMyProfile() async {
    return _get('/v1/auth/me');
  }

  /// Fetch another user's public profile.
  Future<Map<String, dynamic>> getPublicProfile(String userId) async {
    return _get('/v1/users/$userId');
  }

  /// Update the authenticated user's profile.
  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    return _put('/v1/profile/me', data: data);
  }

  /// Upload one or more profile photos via multipart form-data.
  Future<Map<String, dynamic>> uploadPhotos(List<File> photos) async {
    final multipartFiles = await Future.wait(
      photos.map((file) => MultipartFile.fromFile(
            file.path,
            filename: file.path.split(RegExp(r'[/\\]')).last,
          )),
    );

    final formData = FormData.fromMap({
      'photos': multipartFiles,
    });

    return _postFormData('/v1/profile/photos', formData);
  }

  /// Submit biometric verification results.
  Future<Map<String, dynamic>> verifyBiometrics({
    required bool isVoiceVerified,
    required bool isFaceVerified,
    String? bitmojiUrl,
  }) async {
    return _post('/v1/profile/verify-biometrics', data: {
      'isVoiceVerified': isVoiceVerified,
      'isFaceVerified': isFaceVerified,
      if (bitmojiUrl != null) 'bitmojiUrl': bitmojiUrl,
    });
  }

  // ===========================================================================
  // Onboarding endpoints
  // ===========================================================================

  /// Save demographic information during onboarding.
  Future<Map<String, dynamic>> saveDemographics(
    Map<String, dynamic> data,
  ) async {
    return _post('/v1/onboarding/demographics', data: data);
  }

  // ===========================================================================
  // Discovery endpoints
  // ===========================================================================

  /// Fetch the discovery deck (candidate cards).
  Future<List<dynamic>> getDiscoveryDeck() async {
    return _getList('/v1/discovery/deck');
  }

  /// Submit a swipe action on a candidate.
  Future<Map<String, dynamic>> submitSwipe({
    required String targetUserId,
    required String action,
  }) async {
    return _post('/v1/swipes', data: {
      'targetUserId': targetUserId,
      'action': action,
    });
  }

  // ===========================================================================
  // Messages endpoints
  // ===========================================================================

  /// Send a message in a chat room.
  Future<Map<String, dynamic>> sendMessage({
    required String roomId,
    required String body,
    String type = 'text',
    String? mediaUrl,
  }) async {
    return _post('/v1/messages', data: {
      'roomId': roomId,
      'body': body,
      'type': type,
      if (mediaUrl != null) 'mediaUrl': mediaUrl,
    });
  }

  /// Fetch messages for a chat room.
  Future<List<dynamic>> getMessages(String roomId) async {
    return _getList('/v1/messages/$roomId');
  }

  // ===========================================================================
  // Internal HTTP helpers
  // ===========================================================================

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final response = await _dio.get(path);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<List<dynamic>> _getList(String path) async {
    try {
      final response = await _dio.get(path);
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await _dio.post(path, data: data);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<Map<String, dynamic>> _postFormData(
    String path,
    FormData formData,
  ) async {
    try {
      final response = await _dio.post(path, data: formData);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<Map<String, dynamic>> _put(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await _dio.put(path, data: data);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Error wrapping
  // ---------------------------------------------------------------------------

  ApiException _wrapError(DioException e) {
    final statusCode = e.response?.statusCode;
    String message;

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        message = 'Connection timed out. Please check your internet.';
        break;
      case DioExceptionType.receiveTimeout:
        message = 'Server took too long to respond.';
        break;
      case DioExceptionType.sendTimeout:
        message = 'Request timed out while sending data.';
        break;
      case DioExceptionType.connectionError:
        message = 'Could not connect to the server.';
        break;
      case DioExceptionType.badResponse:
        // Try to extract a message from the response body
        final data = e.response?.data;
        if (data is Map<String, dynamic> && data.containsKey('message')) {
          final raw = data['message'];
          message = raw is List ? raw.join(', ') : raw.toString();
        } else {
          message = 'Request failed with status $statusCode.';
        }
        break;
      case DioExceptionType.cancel:
        message = 'Request was cancelled.';
        break;
      default:
        message = e.message ?? 'An unexpected error occurred.';
    }

    return ApiException(
      statusCode: statusCode,
      message: message,
      originalError: e,
    );
  }
}

// =============================================================================
// Riverpod provider
// =============================================================================

/// Global provider for [ApiClient].
final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
