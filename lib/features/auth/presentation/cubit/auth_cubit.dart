import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/auth_repository.dart';
import '../../domain/user_model.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthChecking());

  final AuthRepository _repository;

  /// Dipanggil setelah sesi berakhir agar cache data pengguna dibersihkan.
  void Function()? onSessionCleared;

  bool _checking = false;

  UserModel? get user {
    final state = this.state;
    return state is AuthAuthenticated ? state.user : null;
  }

  Future<void> checkSession() async {
    if (_checking) return;
    _checking = true;
    try {
      final user = await _repository.restoreSession();
      if (isClosed) return;
      if (user == null) {
        emit(const AuthUnauthenticated());
      } else {
        emit(AuthAuthenticated(user));
      }
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(AuthUnauthenticated(message: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(const AuthUnauthenticated(
        message: 'Gagal memeriksa sesi. Silakan masuk kembali.',
      ));
    } finally {
      _checking = false;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final result = await _repository.login(email: email, password: password);
    if (isClosed) return;
    emit(AuthAuthenticated(result.user));
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await _repository.register(
      name: name,
      email: email,
      password: password,
    );
    if (isClosed) return;
    emit(AuthAuthenticated(result.user));
  }

  Future<void> logout() async {
    await _repository.logout();
    if (isClosed) return;
    emit(const AuthUnauthenticated());
    onSessionCleared?.call();
  }

  Future<void> handleUnauthorized() async {
    await _repository.logout();
    if (isClosed) return;
    emit(const AuthUnauthenticated(
      message: 'Sesi berakhir. Silakan masuk kembali.',
    ));
    onSessionCleared?.call();
  }
}
