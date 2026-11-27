class AuthTokenModel {
  AuthTokenModel({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
  });

  final String accessToken;
  final String refreshToken;
  final String tokenType;

  factory AuthTokenModel.fromJson(Map<String, dynamic> json) {
    final accessToken = json['access_token'];
    final refreshToken = json['refresh_token'];
    if (accessToken is! String ||
        accessToken.trim().isEmpty ||
        refreshToken is! String ||
        refreshToken.trim().isEmpty) {
      throw const FormatException('The server returned an invalid session.');
    }
    final tokenType = json['token_type'];
    if (tokenType != null &&
        (tokenType is! String || tokenType.toLowerCase() != 'bearer')) {
      throw const FormatException('Unsupported session token type.');
    }
    return AuthTokenModel(
      accessToken: accessToken,
      refreshToken: refreshToken,
      tokenType: tokenType as String? ?? 'Bearer',
    );
  }
}
