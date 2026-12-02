import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io' show Platform;

/// Singleton environment configuration for the YoUnMe app.
///
/// Reads values from `.env` (via flutter_dotenv) when available,
/// falling back to sensible defaults that differ between the
/// Android emulator (which needs 10.0.2.2 to reach the host)
/// and every other platform.
class EnvConfig {
  static final EnvConfig _instance = EnvConfig._internal();

  factory EnvConfig() => _instance;

  late final String _apiBaseUrl;
  late final String _wsBaseUrl;
  late final String _supabaseUrl;
  late final String _supabaseAnonKey;

  EnvConfig._internal() {
    final bool isAndroidEmulator = _detectAndroid();

    final String defaultApiBase =
        isAndroidEmulator ? 'http://10.0.2.2:3000' : 'http://localhost:3000';
    final String defaultWsBase =
        isAndroidEmulator ? 'ws://10.0.2.2:8081' : 'ws://localhost:8081';

    _apiBaseUrl = dotenv.env['API_BASE_URL'] ?? defaultApiBase;
    _wsBaseUrl = dotenv.env['WS_BASE_URL'] ?? defaultWsBase;
    // Read Supabase credentials from .env with fallback to your project defaults
    _supabaseUrl = dotenv.env['SUPABASE_URL'] ??
        'https://ocacwpazrfaecmckmtbz.supabase.co';
    _supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ??
        'sb_publishable_azCSUuJEQWq3wkAav24-Gg__BJz36YF';
  }

  /// Detect whether we are running on Android.
  /// Returns `false` on platforms where `dart:io` Platform is unavailable
  /// (e.g. Flutter Web).
  static bool _detectAndroid() {
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Public getters
  // ---------------------------------------------------------------------------

  /// Base URL for the REST API (e.g. `http://localhost:3000`).
  String get apiBaseUrl => _apiBaseUrl;

  /// Base URL for the WebSocket server (e.g. `ws://localhost:8080`).
  String get wsBaseUrl => _wsBaseUrl;

  /// Full WebSocket connection URL.
  /// Append the user's access token to authenticate:
  /// ```dart
  /// final url = '${EnvConfig().wsConnectUrl}$accessToken';
  /// ```
  String get wsConnectUrl => '$_wsBaseUrl/ws?token=';
  String get supabaseUrl => _supabaseUrl;
  String get supabaseAnonKey => _supabaseAnonKey;
}
