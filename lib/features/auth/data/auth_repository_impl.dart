import 'package:dio/dio.dart';

import '../../../core/auth/token_storage.dart';
import '../../../core/network/api_client.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_response.dart';
import '../domain/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._api, this._tokens);

  final ApiClient _api;
  final TokenStorage _tokens;

  @override
  Future<UserModel?> restoreSession() async {
    final token = await _tokens.readToken();
    if (token == null || token.isEmpty) return null;
    try {
      return await me();
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await _tokens.clear();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.dio.post<dynamic>(
        '/auth/login',
        data: {'email': email, 'password': password},
        options: Options(extra: const {'skipAuth': true}),
      );
      return _accept(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.dio.post<dynamic>(
        '/auth/register',
        data: {'name': name, 'email': email, 'password': password},
        options: Options(extra: const {'skipAuth': true}),
      );
      return _accept(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<UserModel> me() async {
    try {
      final res = await _api.dio.get<dynamic>('/auth/me');
      final data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException('Respons data pengguna tidak dikenali.');
      }
      final user = UserModel.fromJson(data);
      await _tokens.saveUser(name: user.name, email: user.email);
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<void> logout() => _tokens.clear();

  Future<AuthResponse> _accept(Object? data) async {
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Respons autentikasi tidak dikenali.');
    }
    final auth = AuthResponse.fromJson(data);
    if (auth.accessToken.isEmpty || auth.user.email.isEmpty) {
      throw const ApiException('Respons autentikasi tidak lengkap.');
    }
    await _tokens.saveToken(auth.accessToken);
    await _tokens.saveUser(name: auth.user.name, email: auth.user.email);
    return auth;
  }
}
