import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'secure_token_storage.dart';

/// Unified token storage adapter delegating to [SecureTokenStorage.instance].
class TokenStorage {
  Future<void> saveAccessToken(String token) async {
    final existingRefresh =
        await SecureTokenStorage.instance.getRefreshToken() ?? '';
    final existingUserId = await SecureTokenStorage.instance.getUserId() ?? '';
    await SecureTokenStorage.instance.saveSession(
      accessToken: token,
      refreshToken: existingRefresh,
      userId: existingUserId,
    );
  }

  Future<String?> getAccessToken() =>
      SecureTokenStorage.instance.getAccessToken();

  Future<void> saveRefreshToken(String token) async {
    final existingAccess =
        await SecureTokenStorage.instance.getAccessToken() ?? '';
    final existingUserId = await SecureTokenStorage.instance.getUserId() ?? '';
    await SecureTokenStorage.instance.saveSession(
      accessToken: existingAccess,
      refreshToken: token,
      userId: existingUserId,
    );
  }

  Future<String?> getRefreshToken() =>
      SecureTokenStorage.instance.getRefreshToken();

  Future<void> clearTokens() => SecureTokenStorage.instance.clearSession();

  Future<bool> hasToken() => SecureTokenStorage.instance.hasSession();
}

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
