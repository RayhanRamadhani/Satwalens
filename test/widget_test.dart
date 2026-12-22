// Widget tests untuk halaman autentikasi SatwaLens.
//
// Backend tidak dipanggil di sini: AuthRepository diganti fake supaya test
// tidak bergantung pada jaringan atau plugin secure storage.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:satwalens/core/auth/token_storage.dart';
import 'package:satwalens/core/network/api_client.dart';
import 'package:satwalens/core/settings/settings_cubit.dart';
import 'package:satwalens/core/settings/settings_repository.dart';
import 'package:satwalens/features/auth/domain/auth_repository.dart';
import 'package:satwalens/features/auth/domain/auth_response.dart';
import 'package:satwalens/features/auth/domain/user_model.dart';
import 'package:satwalens/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:satwalens/features/auth/presentation/pages/auth_gate.dart';
import 'package:satwalens/features/auth/presentation/pages/login_page.dart';
import 'package:satwalens/features/scan/presentation/pages/home_page.dart';

class _FakeAuthRepository implements AuthRepository {
  int registerCalls = 0;
  int loginCalls = 0;

  UserModel _user(String name, String email) => UserModel(
        id: 1,
        name: name,
        email: email,
        createdAt: DateTime(2026, 12, 10),
      );

  @override
  Future<UserModel?> restoreSession() async => null;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    return AuthResponse(
      accessToken: 'token-login',
      tokenType: 'bearer',
      user: _user('Pengguna', email),
    );
  }

  @override
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCalls++;
    return AuthResponse(
      accessToken: 'token-register',
      tokenType: 'bearer',
      user: _user(name, email),
    );
  }

  @override
  Future<UserModel> me() async => _user('Pengguna', 'user@example.com');

  @override
  Future<void> logout() async {}
}

Widget _withAuth(AuthCubit cubit, Widget child) {
  final settingsRepo = SettingsRepository.memory(
    baseUrl: 'https://contoh.com',
  );
  final api = ApiClient(settingsRepo, TokenStorage.memory());
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthCubit>.value(value: cubit),
      BlocProvider<SettingsCubit>(
        create: (_) => SettingsCubit(settingsRepo, api),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('AuthGate menampilkan login saat belum ada sesi', (tester) async {
    final cubit = AuthCubit(_FakeAuthRepository());
    await cubit.checkSession();
    addTearDown(cubit.close);

    await tester.pumpWidget(_withAuth(cubit, const AuthGate()));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang!'), findsOneWidget);
  });

  testWidgets('Login form validates required fields', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cubit = AuthCubit(_FakeAuthRepository());
    addTearDown(cubit.close);

    await tester.pumpWidget(_withAuth(cubit, const LoginPage()));
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('Signup link fits on a compact phone screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cubit = AuthCubit(_FakeAuthRepository());
    addTearDown(cubit.close);

    await tester.pumpWidget(_withAuth(cubit, const LoginPage()));

    expect(find.textContaining('Belum punya akun?'), findsOneWidget);
    expect(tester.getRect(find.text('Daftar')).bottom, lessThanOrEqualTo(640));
  });

  testWidgets('Register validasi konfirmasi dan lanjut ke home', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _FakeAuthRepository();
    final cubit = AuthCubit(repository);
    await cubit.checkSession();
    addTearDown(cubit.close);

    final settingsRepo = SettingsRepository.memory(
      baseUrl: 'https://contoh.com',
    );
    final settingsCubit = SettingsCubit(
      settingsRepo,
      ApiClient(settingsRepo, TokenStorage.memory()),
    );
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: cubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
        ],
        child: const MaterialApp(home: AuthGate()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsNWidgets(4));

    await tester.enterText(find.byType(TextFormField).at(0), 'Ayu');
    await tester.enterText(find.byType(TextFormField).at(1), 'ayu@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password');
    await tester.enterText(find.byType(TextFormField).at(3), 'password');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(repository.registerCalls, 1);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.textContaining('Halo, Ayu'), findsOneWidget);
  });
}
