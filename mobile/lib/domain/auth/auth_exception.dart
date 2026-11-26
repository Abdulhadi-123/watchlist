/// A failure the user can act on, such as a wrong password or an email already in use.
/// Network failures are not wrapped in this type.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
