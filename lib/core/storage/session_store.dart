/// Storage boundary for authentication credentials.
///
/// Production Android wiring must use encrypted platform-backed storage.
/// Do not implement this with SharedPreferences or plain-text files.
abstract interface class SessionStore {
  Future<void> save({
    required String accessToken,
    String? refreshToken,
  });

  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<void> clear();
}
