import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure token storage backed by [FlutterSecureStorage].
///
/// Persists access and refresh tokens in the platform keychain / keystore
/// so they survive app restarts while remaining encrypted at rest.
class TokenStorage {
  static const _accessTokenKey = 'younme_access_token';
  static const _refreshTokenKey = 'younme_refresh_token';

  final FlutterSecureStorage _storage;

  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  // ---------------------------------------------------------------------------
  // Access token
  // ---------------------------------------------------------------------------

  /// Persist the JWT access token.
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  /// Read the stored access token, or `null` if none exists.
  Future<String?> getAccessToken() async {
    return _storage.read(key: _accessTokenKey);
  }

  // ---------------------------------------------------------------------------
  // Refresh token
  // ---------------------------------------------------------------------------

  /// Persist the refresh token.
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  /// Read the stored refresh token, or `null` if none exists.
  Future<String?> getRefreshToken() async {
    return _storage.read(key: _refreshTokenKey);
  }

  // ---------------------------------------------------------------------------
  // Utilities
  // ---------------------------------------------------------------------------

  /// Remove both tokens (used on logout / forced re-auth).
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _refreshTokenKey),
    ]);
  }

  /// Returns `true` when an access token is present.
  Future<bool> hasToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}

// -----------------------------------------------------------------------------
// Riverpod provider
// -----------------------------------------------------------------------------

/// Global provider for [TokenStorage].
final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
