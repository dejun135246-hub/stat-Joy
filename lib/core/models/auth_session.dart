/// A server-issued authentication session.
///
/// Tokens must be issued and validated by the backend. Never construct a
/// successful session from client-only form input.
class AuthSession {
  const AuthSession({
    required this.userId,
    required this.accessToken,
    this.refreshToken,
    this.expiresAt,
  });

  final String userId;
  final String accessToken;
  final String? refreshToken;
  final DateTime? expiresAt;

  bool get isExpired =>
      expiresAt != null && !expiresAt!.isAfter(DateTime.now());
}
