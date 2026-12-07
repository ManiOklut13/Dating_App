import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide MultipartFile;

import '../config/env_config.dart';
import 'api_config.dart';
import 'secure_token_storage.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final DioException? originalError;

  ApiException({
    this.statusCode,
    required this.message,
    this.originalError,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  static final ApiClient instance = ApiClient._internal();
  late final Dio dio;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 20),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'bypass-tunnel-reminder': 'true',
        },
      ),
    );

    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final isPublicAuth = options.path.contains('/v1/auth/signin') ||
              options.path.contains('/v1/auth/signup') ||
              options.path.contains('/v1/auth/refresh') ||
              options.path.contains('/v1/auth/otp/send') ||
              options.path.contains('/v1/auth/otp/verify') ||
              options.path.contains('/v1/auth/forgot-password') ||
              options.path.contains('/v1/auth/reset-password');

          if (!isPublicAuth) {
            String? token = await SecureTokenStorage.instance.getAccessToken();
            if (token == null || token.isEmpty) {
              try {
                token = Supabase.instance.client.auth.currentSession?.accessToken;
              } catch (_) {}
            }
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          if (kDebugMode) {
            debugPrint('[API → ${options.method}] ${options.uri}');
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          if (error.response?.statusCode == 401) {
            final isRefreshRequest =
                error.requestOptions.path.contains('/v1/auth/refresh');
            final isSignInRequest =
                error.requestOptions.path.contains('/v1/auth/signin');

            if (!isRefreshRequest && !isSignInRequest) {
              final refreshToken =
                  await SecureTokenStorage.instance.getRefreshToken();
              if (refreshToken != null && refreshToken.isNotEmpty) {
                try {
                  final refreshResponse = await Dio(
                    BaseOptions(
                      baseUrl: ApiConfig.baseUrl,
                      connectTimeout: const Duration(seconds: 10),
                      receiveTimeout: const Duration(seconds: 10),
                    ),
                  ).post(
                    ApiConfig.refresh,
                    data: {'refresh_token': refreshToken},
                  );

                  if (refreshResponse.statusCode == 200 &&
                      refreshResponse.data != null) {
                    final data = refreshResponse.data;
                    final session = data['session'];
                    final user = data['user'];

                    if (session != null && session['access_token'] != null) {
                      final newAccessToken = session['access_token'].toString();
                      final newRefreshToken =
                          (session['refresh_token'] ?? refreshToken).toString();
                      final userId = (user?['id'] ??
                              user?['uid'] ??
                              await SecureTokenStorage.instance.getUserId() ??
                              '')
                          .toString();

                      await SecureTokenStorage.instance.saveSession(
                        accessToken: newAccessToken,
                        refreshToken: newRefreshToken,
                        userId: userId,
                      );

                      final retryOptions = error.requestOptions;
                      retryOptions.headers['Authorization'] =
                          'Bearer $newAccessToken';

                      final retryResponse = await dio.fetch(retryOptions);
                      return handler.resolve(retryResponse);
                    }
                  }
                } catch (_) {
                  await SecureTokenStorage.instance.clearSession();
                }
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<void> updateBaseUrl(String url) async {
    EnvConfig().setRuntimeApiBaseUrl(url);
    dio.options.baseUrl = EnvConfig().apiBaseUrl;
    await SecureTokenStorage.instance.saveApiBaseUrl(EnvConfig().apiBaseUrl);
  }

  Future<String?> resolveUserId() async {
    final stored = await SecureTokenStorage.instance.getUserId();
    if (stored != null && stored.isNotEmpty) return stored;
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Profile & Users
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> getMyProfile() => _get(ApiConfig.currentUser);

  Future<Map<String, dynamic>> getPublicProfile(String userId) =>
      _get('${ApiConfig.users}/$userId');

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) =>
      _put(ApiConfig.profileMe, data: data);

  Future<Map<String, dynamic>> uploadPhotos(List<File> photos) async {
    final multipartFiles = await Future.wait(
      photos.map(
        (file) => MultipartFile.fromFile(
          file.path,
          filename: file.path.split(RegExp(r'[/\\]')).last,
        ),
      ),
    );
    final formData = FormData.fromMap({'photos': multipartFiles});
    return _postFormData(ApiConfig.profilePhotos, formData);
  }

  Future<Map<String, dynamic>> verifyBiometrics({
    required bool isVoiceVerified,
    required bool isFaceVerified,
    String? bitmojiUrl,
  }) =>
      _post(ApiConfig.verifyBiometrics, data: {
        'is_voice_verified': isVoiceVerified,
        'is_face_verified': isFaceVerified,
        if (bitmojiUrl != null) 'bitmoji_url': bitmojiUrl,
      });

  // ---------------------------------------------------------------------------
  // Discovery & Home
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> getDiscoveryDeck({
    double? radiusKm,
    int? minAge,
    int? maxAge,
  }) =>
      _get(ApiConfig.discoveryDeck, queryParameters: {
        if (radiusKm != null) 'radius_km': radiusKm.round().toString(),
        if (minAge != null) 'min_age': minAge.toString(),
        if (maxAge != null) 'max_age': maxAge.toString(),
      });

  Future<Map<String, dynamic>> getDiscoveryMap() =>
      _get(ApiConfig.discoveryMap);

  Future<Map<String, dynamic>> recordSwipe({
    required String targetId,
    required String action, // like | dislike | spark | snooze
  }) =>
      _post(ApiConfig.swipes, data: {
        'target_id': targetId,
        'action': action,
      });

  Future<Map<String, dynamic>> revertSwipe() =>
      _post(ApiConfig.swipesRevert, data: {});

  Future<Map<String, dynamic>> getHomeFeed() => _get(ApiConfig.homeFeed);

  Future<Map<String, dynamic>> spinWheel() =>
      _post(ApiConfig.spinWheel, data: {});

  // ---------------------------------------------------------------------------
  // Connect, Matches, Conversations & Messages
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> getMatches() => _get(ApiConfig.matches);

  Future<Map<String, dynamic>> getLikesYou() => _get(ApiConfig.likesYou);

  Future<Map<String, dynamic>> getConversations() =>
      _get(ApiConfig.conversations);

  Future<Map<String, dynamic>> getConversationMessages(
    String conversationId, {
    int? page,
    int? limit,
  }) =>
      _get(
        '${ApiConfig.conversations}/$conversationId/messages',
        queryParameters: {
          if (page != null) 'page': page,
          if (limit != null) 'limit': limit,
        },
      );

  Future<Map<String, dynamic>> sendConversationMessage({
    required String conversationId,
    required String rawContent,
    String messageType = 'text',
    int? vanishSeconds,
  }) =>
      _post('${ApiConfig.conversations}/$conversationId/messages', data: {
        'room_id': conversationId,
        'raw_content': rawContent,
        'message_type': messageType,
        if (vanishSeconds != null) 'vanish_seconds': vanishSeconds,
      });

  Future<Map<String, dynamic>> sendMessage({
    required String roomId,
    required String rawContent,
    String messageType = 'text',
  }) =>
      _post(ApiConfig.messages, data: {
        'room_id': roomId,
        'raw_content': rawContent,
        'message_type': messageType,
      });

  Future<Map<String, dynamic>> getIcebreakers() => _get(ApiConfig.icebreakers);

  Future<Map<String, dynamic>> getIncomingRequests() =>
      _get(ApiConfig.incomingRequests);

  Future<Map<String, dynamic>> getOutgoingRequests() =>
      _get(ApiConfig.outgoingRequests);

  Future<Map<String, dynamic>> actOnRequest({
    required String requestId,
    required String action, // accept | reject
  }) =>
      _post('/v1/chats/requests/$requestId/action', data: {'action': action});

  Future<Map<String, dynamic>> chatSettingsAction({
    required String conversationId,
    required String action, // block | restrict | report | unmatch
    String? reason,
  }) =>
      _post('${ApiConfig.conversations}/$conversationId/settings/action',
          data: {
            'action': action,
            if (reason != null && reason.isNotEmpty) 'reason': reason,
          });

  // ---------------------------------------------------------------------------
  // Meetup & Plan a Date / After the Date
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> scheduleMeetup(Map<String, dynamic> payload) =>
      _post(ApiConfig.meetupSchedule, data: payload);

  Future<Map<String, dynamic>> listMeetups({String? status}) =>
      _get(ApiConfig.meetup, queryParameters: {
        if (status != null) 'status': status,
      });

  Future<Map<String, dynamic>> getMeetupById(String id) =>
      _get('${ApiConfig.meetup}/$id');

  Future<Map<String, dynamic>> acceptMeetup(String id) =>
      _patch('${ApiConfig.meetup}/$id/accept');

  Future<Map<String, dynamic>> declineMeetup(String id, {String? reason}) =>
      _patch('${ApiConfig.meetup}/$id/decline',
          data: {if (reason != null) 'reason': reason});

  Future<Map<String, dynamic>> rescheduleMeetup(
    String id,
    Map<String, dynamic> payload,
  ) =>
      _patch('${ApiConfig.meetup}/$id/reschedule', data: payload);

  Future<Map<String, dynamic>> cancelMeetup(String id, {String? reason}) =>
      _patch('${ApiConfig.meetup}/$id/cancel',
          data: {if (reason != null) 'reason': reason});

  Future<Map<String, dynamic>> addMeetupTodo(String meetupId, String text) =>
      _post('${ApiConfig.meetup}/$meetupId/todos', data: {'text': text});

  Future<Map<String, dynamic>> updateMeetupTodo(
    String meetupId,
    String todoId, {
    bool? isCompleted,
    String? text,
  }) =>
      _patch('${ApiConfig.meetup}/$meetupId/todos/$todoId', data: {
        if (isCompleted != null) 'is_completed': isCompleted,
        if (text != null) 'text': text,
      });

  Future<Map<String, dynamic>> addMeetupMemory({
    required String meetupId,
    required String photoUri,
    String? customGiftNote,
  }) =>
      _post('${ApiConfig.meetup}/$meetupId/memories', data: {
        'photo_uri': photoUri,
        if (customGiftNote != null) 'custom_gift_note': customGiftNote,
      });

  Future<Map<String, dynamic>> getMeetupMemories(String meetupId) =>
      _get('${ApiConfig.meetup}/$meetupId/memories');

  Future<Map<String, dynamic>> submitMeetupRating({
    required String meetupId,
    required int overallRating,
    String? feedback,
    List<String>? tags,
  }) =>
      _post('${ApiConfig.meetup}/$meetupId/rating', data: {
        'overall_rating': overallRating,
        if (feedback != null) 'feedback': feedback,
        if (tags != null) 'highlight_tags': tags,
      });

  Future<Map<String, dynamic>> reportMeetup({
    required String meetupId,
    required String reason,
  }) =>
      _post('${ApiConfig.meetup}/$meetupId/report', data: {'reason': reason});

  // ---------------------------------------------------------------------------
  // Calls
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> createCallToken({
    required String calleeId,
    required String kind, // audio | video | random
    bool anonymousAvatar = false,
    String? matchId,
  }) =>
      _post(ApiConfig.callsToken, data: {
        'callee_id': calleeId,
        'kind': kind,
        'anonymous_avatar': anonymousAvatar,
        if (matchId != null) 'match_id': matchId,
      });

  Future<Map<String, dynamic>> callHeartbeat(String callId) =>
      _post('${ApiConfig.calls}/$callId/heartbeat', data: {});

  Future<Map<String, dynamic>> endCall(
    String callId, {
    int? rating,
    String? feedback,
  }) =>
      _post('${ApiConfig.calls}/$callId/end', data: {
        if (rating != null) 'rating': rating,
        if (feedback != null) 'feedback': feedback,
      });

  Future<Map<String, dynamic>> submitCallRating(
    String callId, {
    required int rating,
    String? feedback,
    bool isCaller = true,
  }) =>
      _post('${ApiConfig.calls}/$callId/rating', data: {
        'rating': rating,
        if (feedback != null) 'feedback': feedback,
        'is_caller': isCaller,
      });

  Future<Map<String, dynamic>> randomCallMatch({String kind = 'audio'}) =>
      _post(ApiConfig.callsRandomMatch, data: {'kind': kind});

  Future<Map<String, dynamic>> getConversationCallHistory(
          String conversationId) =>
      _get('${ApiConfig.conversations}/$conversationId/call-history');

  // ---------------------------------------------------------------------------
  // Chat Requests
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> sendMessageRequest({
    required String targetUserId,
    required String message,
    String messageType = 'text',
  }) =>
      _post('${ApiConfig.baseUrl}/v1/chats/requests', data: {
        'target_user_id': targetUserId,
        'message': message,
        'message_type': messageType,
      });

  Future<Map<String, dynamic>> getIncomingChatRequests() =>
      _get('${ApiConfig.baseUrl}/v1/chats/requests/incoming');

  Future<Map<String, dynamic>> getOutgoingChatRequests() =>
      _get('${ApiConfig.baseUrl}/v1/chats/requests/outgoing');

  Future<Map<String, dynamic>> actionOnChatRequest({
    required String requestId,
    required String action,
  }) =>
      _post('${ApiConfig.baseUrl}/v1/chats/requests/$requestId/action',
          data: {'action': action});

  // ---------------------------------------------------------------------------
  // Wallet
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> getWallet() => _get(ApiConfig.wallet);

  Future<Map<String, dynamic>> validatePromoCode({
    required String packageId,
    required String promoCode,
  }) =>
      _post('${ApiConfig.wallet}/promo/validate', data: {
        'package_id': packageId,
        'promo_code': promoCode.trim().toUpperCase(),
      });

  Future<Map<String, dynamic>> purchaseCoins({
    required String packageId,
    String? promoCode,
    String? paymentId,
  }) =>
      _post(ApiConfig.walletPurchase, data: {
        'package_id': packageId,
        if (promoCode != null && promoCode.trim().isNotEmpty)
          'promo_code': promoCode.trim().toUpperCase(),
        if (paymentId != null) 'razorpay_payment_id': paymentId,
        'idempotency_key': 'pur_${DateTime.now().millisecondsSinceEpoch}',
      });

  Future<Map<String, dynamic>> requestPayout({
    required int coinsToWithdraw,
    required String upiId,
  }) =>
      _post(ApiConfig.walletPayout, data: {
        'coins_to_withdraw': coinsToWithdraw,
        'upi_id': upiId,
        'idempotency_key': 'pay_${DateTime.now().millisecondsSinceEpoch}',
      });

  // ---------------------------------------------------------------------------
  // HTTP helpers
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await dio.get(path, queryParameters: queryParameters);
      return _asMap(response.data);
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await dio.post(path, data: data);
      return _asMap(response.data);
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<Map<String, dynamic>> _put(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await dio.put(path, data: data);
      return _asMap(response.data);
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<Map<String, dynamic>> _patch(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await dio.patch(path, data: data);
      return _asMap(response.data);
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Future<Map<String, dynamic>> _postFormData(
    String path,
    FormData formData,
  ) async {
    try {
      final response = await dio.post(path, data: formData);
      return _asMap(response.data);
    } on DioException catch (e) {
      throw _wrapError(e);
    }
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {'data': data};
  }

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
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          final raw = data['message'];
          message = raw is List ? raw.join(', ') : raw.toString();
        } else {
          message = 'Request failed with status $statusCode.';
        }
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

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient.instance);
