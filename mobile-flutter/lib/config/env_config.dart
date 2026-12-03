import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Singleton environment configuration for the YoUnMe app.
///
/// Priority:
/// 1. `--dart-define=API_BASE_URL=...`
/// 2. `.env` value loaded by `flutter_dotenv` (when initialized)
/// 3. Platform default (`http://10.0.2.2:8080` on Android emulator, `http://localhost:8080` otherwise)
class EnvConfig {
  static final EnvConfig _instance = EnvConfig._internal();

  factory EnvConfig() => _instance;

  static const String _dartDefineApiBaseUrl =
      String.fromEnvironment('API_BASE_URL');
  static const String _dartDefineWsBaseUrl =
      String.fromEnvironment('WS_BASE_URL');
  static const String _dartDefineSupabaseUrl =
      String.fromEnvironment('SUPABASE_URL');
  static const String _dartDefineSupabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  late String _apiBaseUrl;
  late String _wsBaseUrl;
  late final String _supabaseUrl;
  late final String _supabaseAnonKey;

  EnvConfig._internal() {
    final bool isAndroid = _detectAndroid();

    final String defaultApiBase =
        isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080';
    final String defaultWsBase =
        isAndroid ? 'ws://10.0.2.2:8081' : 'ws://localhost:8081';

    _apiBaseUrl = _firstNonEmpty([
      _dartDefineApiBaseUrl,
      _readDotEnv('API_BASE_URL'),
      defaultApiBase,
    ]);
    _wsBaseUrl = _firstNonEmpty([
      _dartDefineWsBaseUrl,
      _readDotEnv('WS_BASE_URL'),
      defaultWsBase,
    ]);
    _supabaseUrl = _firstNonEmpty([
      _dartDefineSupabaseUrl,
      _readDotEnv('SUPABASE_URL'),
      'https://ocacwpazrfaecmckmtbz.supabase.co',
    ]);
    _supabaseAnonKey = _firstNonEmpty([
      _dartDefineSupabaseAnonKey,
      _readDotEnv('SUPABASE_ANON_KEY'),
      'sb_publishable_azCSUuJEQWq3wkAav24-Gg__BJz36YF',
    ]);
  }

  static String? _readDotEnv(String key) {
    try {
      if (!dotenv.isInitialized) return null;
      return dotenv.env[key];
    } catch (_) {
      return null;
    }
  }

  static String _firstNonEmpty(List<String?> values) {
    for (final v in values) {
      if (v != null && v.trim().isNotEmpty) return v.trim();
    }
    return '';
  }

  static bool _detectAndroid() {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  /// Base URL for the NestJS REST API (`http://10.0.2.2:8080` on Android emulator).
  String get apiBaseUrl => _apiBaseUrl;

  void setRuntimeApiBaseUrl(String url) {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) {
      _apiBaseUrl = trimmed;
    }
  }

  /// Base URL for the Go Real-Time WebSocket server (`ws://10.0.2.2:8081` on Android emulator).
  String get wsBaseUrl => _wsBaseUrl;

  /// Full WebSocket connection URL (appends token query parameter).
  String get wsConnectUrl => '$_wsBaseUrl/ws?token=';

  /// Supabase Project URL.
  String get supabaseUrl => _supabaseUrl;

  /// Supabase Publishable / Anon Key.
  String get supabaseAnonKey => _supabaseAnonKey;
}
