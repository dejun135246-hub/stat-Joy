import '../models/auth_session.dart';
import '../models/player_profile.dart';
import '../network/api_client.dart';
import '../storage/session_store.dart';
import 'auth_service.dart';

/// REST-backed authentication adapter. Requires a deployed StarJoy API and
/// an encrypted [SessionStore] implementation supplied by the Android app.
class RestAuthService implements AuthService {
  RestAuthService({
    required ApiClient apiClient,
    required SessionStore sessionStore,
  })  : _apiClient = apiClient,
        _sessionStore = sessionStore;

  final ApiClient _apiClient;
  final SessionStore _sessionStore;

  @override
  Future<AuthSession> signIn({
    required String account,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/v1/auth/login',
      body: {'account': account.trim(), 'password': password},
    );
    return _saveSession(data);
  }

  @override
  Future<AuthSession> signUp({
    required String account,
    required String password,
    required String displayName,
  }) async {
    final data = await _apiClient.post(
      '/v1/auth/register',
      body: {
        'account': account.trim(),
        'password': password,
        'display_name': displayName.trim(),
      },
    );
    return _saveSession(data);
  }

  Future<AuthSession> _saveSession(Map<String, dynamic> data) async {
    final accessToken = data['access_token'];
    final userId = data['user_id'];
    if (accessToken is! String || accessToken.isEmpty ||
        userId is! String || userId.isEmpty) {
      throw const AuthFailure('登入服務回應資料不完整', code: 'invalid_response');
    }

    final refreshToken = data['refresh_token'];
    final expiresAtValue = data['expires_at'];
    final expiresAt = expiresAtValue is String
        ? DateTime.tryParse(expiresAtValue)
        : null;

    final normalizedRefreshToken = refreshToken is String ? refreshToken : null;
    await _sessionStore.save(
      accessToken: accessToken,
      refreshToken: normalizedRefreshToken,
    );
    return AuthSession(
      userId: userId,
      accessToken: accessToken,
      refreshToken: normalizedRefreshToken,
      expiresAt: expiresAt,
    );
  }

  @override
  Future<void> signOut() async {
    final token = await _sessionStore.readAccessToken();
    try {
      if (token != null) {
        await _apiClient.post('/v1/auth/logout', accessToken: token);
      }
    } finally {
      await _sessionStore.clear();
    }
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final token = await _sessionStore.readAccessToken();
    if (token == null || token.isEmpty) return null;
    final refreshToken = await _sessionStore.readRefreshToken();
    try {
      final data = await _apiClient.get('/v1/me', accessToken: token);
      final profile = data['profile'];
      final userId = data['user_id'] ??
          (profile is Map<String, dynamic> ? profile['id'] : null);
      if (userId is! String || userId.isEmpty) {
        throw const AuthFailure('登入狀態驗證回應不完整', code: 'invalid_response');
      }
      return AuthSession(
        userId: userId,
        accessToken: token,
        refreshToken: refreshToken,
      );
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      if (refreshToken == null || refreshToken.isEmpty) {
        await _sessionStore.clear();
        return null;
      }
      try {
        final refreshed = await _apiClient.post(
          '/v1/auth/refresh',
          body: {'refresh_token': refreshToken},
        );
        return await _saveSession(refreshed);
      } on ApiException {
        await _sessionStore.clear();
        return null;
      }
    }
  }

  @override
  Future<PlayerProfile> fetchCurrentProfile() async {
    final token = await _sessionStore.readAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthFailure('請先登入', code: 'unauthenticated');
    }
    final data = await _apiClient.get('/v1/me', accessToken: token);
    final profile = data['profile'];
    if (profile is! Map<String, dynamic>) {
      throw const AuthFailure('玩家資料格式不正確', code: 'invalid_profile');
    }
    final id = profile['id'];
    final displayName = profile['display_name'];
    if (id is! String || displayName is! String) {
      throw const AuthFailure('玩家資料缺少必要欄位', code: 'invalid_profile');
    }
    return PlayerProfile(
      id: id,
      displayName: displayName,
      avatarUrl: profile['avatar_url'] is String
          ? profile['avatar_url'] as String
          : null,
      bio: profile['bio'] is String ? profile['bio'] as String : '',
      level: profile['level'] is int ? profile['level'] as int : 1,
      isVerified: profile['is_verified'] == true,
    );
  }
}
