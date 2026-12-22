import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../scan/presentation/widgets/api_settings_fab.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_widgets.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await context.read<AuthCubit>().login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal masuk. Periksa koneksi lalu coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final sessionMessage =
        authState is AuthUnauthenticated ? authState.message : null;
    final message = _error ?? sessionMessage;

    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: AuthPageBackground(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 760;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: compact ? 0 : 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            tooltip: 'Pengaturan server',
                            onPressed: _submitting
                                ? null
                                : () => showApiSettingsDialog(context),
                            style: IconButton.styleFrom(
                              foregroundColor: AppColors.textSlate,
                              backgroundColor: AppColors.white,
                              side: const BorderSide(
                                color: AppColors.borderLight,
                              ),
                            ),
                            icon: const Icon(Icons.settings_outlined),
                          ),
                        ),
                        AuthBrand(compact: compact),
                        SizedBox(height: compact ? 12 : 36),
                        const Text(
                          'Selamat datang!',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        const Text(
                          'Masuk dan lanjutkan petualangan mengenal satwa.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        if (message != null) ...[
                          SizedBox(height: compact ? 10 : 14),
                          _AuthMessage(message: message),
                        ],
                        SizedBox(height: compact ? 12 : 28),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          enabled: !_submitting,
                          decoration: authInputDecoration(
                            label: 'Email',
                            hint: 'nama@email.com',
                            icon: Icons.mail_outline_rounded,
                            compact: compact,
                          ),
                          validator: _validateEmail,
                        ),
                        SizedBox(height: compact ? 8 : 18),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          enabled: !_submitting,
                          onFieldSubmitted: (_) => _login(),
                          decoration:
                              authInputDecoration(
                                label: 'Kata sandi',
                                hint: 'Masukkan kata sandi',
                                icon: Icons.lock_outline_rounded,
                                compact: compact,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan kata sandi'
                                      : 'Sembunyikan kata sandi',
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                          validator: (value) => (value ?? '').isEmpty
                              ? 'Kata sandi wajib diisi'
                              : null,
                        ),
                        SizedBox(height: compact ? 4 : 8),
                        _buildOptionsRow(),
                        SizedBox(height: compact ? 8 : 24),
                        SizedBox(
                          height: compact ? 50 : 54,
                          child: FilledButton(
                            onPressed: _submitting ? null : _login,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.greenDark,
                              foregroundColor: AppColors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Text('Masuk'),
                          ),
                        ),
                        SizedBox(height: compact ? 8 : 20),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: _submitting
                                  ? null
                                  : () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const RegisterPage(),
                                        ),
                                      ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.greenText,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Daftar',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Masukkan alamat email yang valid';
    }
    return null;
  }

  Widget _buildOptionsRow() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reset kata sandi belum tersedia.')),
        ),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.greenText,
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        child: const Text(
          'Lupa kata sandi?',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _AuthMessage extends StatelessWidget {
  const _AuthMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.redBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 18, color: AppColors.redText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.redText,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
