import '../models/auth_session.dart';
import '../models/player_profile.dart';

/// Authentication boundary for the StarJoy app.
///
/// A production implementation must call a trusted backend over HTTPS.
/// Passwords and tokens must never be written to logs or ordinary preferences.
abstract interface class AuthService {
  Future<AuthSession> signIn({
    required String account,
    required String password,
  });

  Future<AuthSession> signUp({
    required String account,
    required String password,
    required String displayName,
  });

  Future<void> signOut();

  Future<AuthSession?> restoreSession();

  Future<PlayerProfile> fetchCurrentProfile();
}

/// Safe, user-displayable authentication failure.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}
