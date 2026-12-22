import 'auth_response.dart';
import 'user_model.dart';

abstract class AuthRepository {
  /// Mengembalikan user bila token masih valid; null bila belum login.
  Future<UserModel?> restoreSession();

  Future<AuthResponse> login({
    required String email,
    required String password,
  });

  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
  });

  Future<UserModel> me();

  Future<void> logout();
}
