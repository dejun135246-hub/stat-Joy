import 'api_client.dart';
import '../services/auth_service.dart';
import '../services/rest_auth_service.dart';
import '../storage/secure_session_store.dart';

/// Creates the real backend authentication service when an API origin is set.
///
/// Configure with:
/// --dart-define=STARJOY_API_BASE_URL=https://your-api.example
/// Returns null in local preview builds without a configured backend; this
/// prevents the UI from pretending that offline demo mode is authenticated.
AuthService? createAuthService() {
  const baseUrl = String.fromEnvironment('STARJOY_API_BASE_URL');
  if (baseUrl.isEmpty) return null;

  final uri = Uri.tryParse(baseUrl);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    throw StateError('STARJOY_API_BASE_URL 必須是有效的 HTTPS 網址');
  }

  return RestAuthService(
    apiClient: ApiClient(baseUrl: baseUrl),
    sessionStore: SecureSessionStore(),
  );
}
