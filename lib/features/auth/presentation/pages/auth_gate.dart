import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../scan/presentation/pages/home_page.dart';
import '../../../scan/presentation/pages/splash_page.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import 'login_page.dart';

/// Menentukan halaman awal berdasarkan sesi yang tersimpan.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<AuthCubit>();
    if (cubit.state is AuthChecking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) cubit.checkSession();
      });
    }
  }

  void _closePushedRoutes(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.runtimeType != current.runtimeType,
      listener: (context, state) {
        if (state is AuthAuthenticated || state is AuthUnauthenticated) {
          _closePushedRoutes(context);
        }
      },
      child: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          return switch (state) {
            AuthChecking() => const SplashPage(),
            AuthAuthenticated() => const HomePage(),
            AuthUnauthenticated(:final message) =>
              LoginPage(key: ValueKey('login-${message ?? ''}')),
          };
        },
      ),
    );
  }
}
