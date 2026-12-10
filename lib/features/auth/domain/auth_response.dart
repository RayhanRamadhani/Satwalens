import 'user_model.dart';

class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    required this.tokenType,
    required this.user,
  });

  final String accessToken;
  final String tokenType;
  final UserModel user;

  factory AuthResponse.fromJson(Map<String, dynamic> j) => AuthResponse(
        accessToken: (j['access_token'] ?? '') as String,
        tokenType: (j['token_type'] ?? 'bearer') as String,
        user: UserModel.fromJson(
          (j['user'] as Map<String, dynamic>?) ?? const {},
        ),
      );
}
