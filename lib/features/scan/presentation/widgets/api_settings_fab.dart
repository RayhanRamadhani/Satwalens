import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';

class ApiSettingsFab extends StatelessWidget {
  const ApiSettingsFab({super.key});

  @override
  Widget build(BuildContext context) {
    final configured = context.watch<SettingsCubit>().state.isConfigured;
    return FloatingActionButton.small(
      heroTag: 'api-settings-fab',
      tooltip: 'Pengaturan',
      backgroundColor:
          configured ? AppColors.white : AppColors.orangeSoft,
      foregroundColor:
          configured ? AppColors.textPrimary : AppColors.orangeText,
      onPressed: () => showApiSettingsDialog(context),
      child: Icon(configured ? Icons.cloud_done : Icons.settings),
    );
  }
}

Future<void> showApiSettingsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const _ApiSettingsDialog(),
  );
}

class _ApiSettingsDialog extends StatefulWidget {
  const _ApiSettingsDialog();

  @override
  State<_ApiSettingsDialog> createState() => _ApiSettingsDialogState();
}

class _ApiSettingsDialogState extends State<_ApiSettingsDialog> {
  late final TextEditingController _domain;
  bool _busy = false;
  String? _feedback;
  bool _feedbackOk = false;

  @override
  void initState() {
    super.initState();
    _domain = TextEditingController(
      text: context.read<SettingsCubit>().state.baseUrl,
    );
  }

  @override
  void dispose() {
    _domain.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) return;
    _domain.text = text.trim();
    _domain.selection =
        TextSelection.collapsed(offset: _domain.text.length);
  }

  void _setFeedback(String message, {required bool ok}) {
    if (!mounted) return;
    setState(() {
      _feedback = message;
      _feedbackOk = ok;
    });
  }

  Future<void> _test() async {
    setState(() => _busy = true);
    try {
      final result =
          await context.read<SettingsCubit>().testConnection(_domain.text);
      _setFeedback(result.message, ok: result.ok);
    } on FormatException catch (e) {
      _setFeedback(e.message, ok: false);
    } catch (_) {
      _setFeedback('Gagal menguji koneksi. Coba lagi.', ok: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = true);
    try {
      await context.read<SettingsCubit>().save(_domain.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(content: Text('Pengaturan server disimpan.')),
      );
    } on FormatException catch (e) {
      _setFeedback(e.message, ok: false);
    } catch (_) {
      _setFeedback('Gagal menyimpan pengaturan. Coba lagi.', ok: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    setState(() => _busy = true);
    try {
      await context.read<SettingsCubit>().reset();
      _domain.clear();
      _setFeedback('Domain direset.', ok: true);
    } catch (_) {
      _setFeedback('Gagal mereset pengaturan. Coba lagi.', ok: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu akan kembali ke halaman masuk.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final auth = context.read<AuthCubit>();
    Navigator.of(context).pop();
    await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return AlertDialog(
      title: const Text('Pengaturan'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (user != null) ...[
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.greenMint,
                      child: Text(
                        user.name.trim().isEmpty
                            ? '?'
                            : user.name.trim()[0].toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.greenTitle,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                controller: _domain,
                enabled: !_busy,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Domain / Base URL',
                  hintText: 'https://server.contoh.com',
                  suffixIcon: IconButton(
                    tooltip: 'Tempel',
                    onPressed: _busy ? null : _paste,
                    icon: const Icon(Icons.content_paste),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Domain server tempat aplikasi terhubung. Kamu akan masuk dengan akunmu.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              if (_feedback != null) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _feedbackOk ? Icons.check_circle : Icons.error_outline,
                      size: 18,
                      color: _feedbackOk
                          ? AppColors.green
                          : AppColors.redText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _feedback!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _feedbackOk
                              ? AppColors.greenTitle
                              : AppColors.redText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (user != null)
          TextButton(
            onPressed: _busy ? null : _logout,
            child: const Text('Keluar'),
          ),
        TextButton(
          onPressed: _busy ? null : _reset,
          child: const Text('Reset'),
        ),
        OutlinedButton(
          onPressed: _busy ? null : _test,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Tes Koneksi'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
