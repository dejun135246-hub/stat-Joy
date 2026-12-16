import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'session_store.dart';

/// Android-backed encrypted storage for StarJoy authentication tokens.
///
/// Uses flutter_secure_storage's Android Keystore-backed encryption defaults.
/// Tokens are stored under dedicated keys; clearing the session never wipes
/// unrelated secure-storage entries owned by other app features.
class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'starjoy.auth.access_token';
  static const _refreshTokenKey = 'starjoy.auth.refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<void> save({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    if (refreshToken == null || refreshToken.isEmpty) {
      await _storage.delete(key: _refreshTokenKey);
    } else {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  @override
  Future<String?> readAccessToken() =>
      _storage.read(key: _accessTokenKey);

  @override
  Future<String?> readRefreshToken() =>
      _storage.read(key: _refreshTokenKey);

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }
}
