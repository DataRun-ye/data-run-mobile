/// The session's tokens, as login answers them (read by
/// SessionTokensReader).
class AuthResponse {
  const AuthResponse({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}
