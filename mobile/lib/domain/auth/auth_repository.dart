import 'auth_session.dart';

abstract class AuthRepository {
  Future<AuthSession> register({
    required String email,
    required String password,
    required String displayName,
  });

  Future<AuthSession> login({required String email, required String password});

  /// Exchanges a refresh token for a new pair. The old refresh token is dead after this call.
  Future<AuthSession> refresh(String refreshToken);

  Future<void> logout(String refreshToken);
}
