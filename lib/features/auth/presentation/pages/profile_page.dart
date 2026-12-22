import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_format.dart';
import '../../../bookmark/domain/bookmark.dart';
import '../../../bookmark/presentation/cubit/bookmark_cubit.dart';
import '../../../bookmark/presentation/cubit/bookmark_state.dart';
import '../../../bookmark/presentation/pages/bookmarks_page.dart';
import '../../../scan/presentation/pages/animal_detail_page.dart';
import '../../../scan/presentation/pages/live_camera_page.dart';
import '../../../scan/presentation/widgets/api_settings_fab.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final BookmarkCubit _bookmarks;

  @override
  void initState() {
    super.initState();
    _bookmarks = sl<BookmarkCubit>()..ensureLoaded();
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu akan kembali ke halaman masuk.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (shouldLogout != true || !mounted) return;
    await context.read<AuthCubit>().logout();
  }

  void _openBookmarks() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const BookmarksPage()));
  }

  void _openScan() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LiveCameraPage()));
  }

  void _openDetail(BookmarkModel item) {
    final info = item.info;
    if (info == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnimalDetailPage(info: info, confidence: 1.0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<AuthCubit>().state) {
      AuthAuthenticated(:final user) => user,
      _ => null,
    };
    final name = user?.name ?? 'Pengguna';
    final email = user?.email ?? '';

    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 16, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Profil Saya',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Pengaturan server',
                    onPressed: () => showApiSettingsDialog(context),
                    style: IconButton.styleFrom(
                      foregroundColor: AppColors.textSlate,
                      backgroundColor: AppColors.surfaceMuted,
                    ),
                    icon: const Icon(Icons.settings_rounded),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Keluar',
                    onPressed: _logout,
                    style: IconButton.styleFrom(
                      foregroundColor: AppColors.redText,
                      backgroundColor: AppColors.redSoft,
                    ),
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<BookmarkCubit, BookmarkState>(
                bloc: _bookmarks,
                builder: (context, state) {
                  final items = state.items;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      _IdentityCard(name: name, email: email),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Satwa yang pernah discan',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Ketuk satwa untuk membuka detailnya.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _openBookmarks,
                            icon: const Icon(Icons.bookmark_border_rounded),
                            label: const Text('Bookmark'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.greenText,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (state.loading && !state.loaded)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (items.isEmpty)
                        _EmptyState(
                          error: state.error,
                          onRetry: () => _bookmarks.load(force: true),
                          onScan: _openScan,
                        )
                      else
                        ...items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ScannedAnimalTile(
                              name: item.info?.nameId ?? item.animalKey,
                              emoji: item.info?.emoji ?? '🐾',
                              diet: item.info?.diet ?? '-',
                              savedAt: item.createdAt,
                              onTap: () => _openDetail(item),
                            ),
                          ),
                        ),
                      if (items.isNotEmpty) ...[
                        if (state.error != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            state.error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.redText,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _openBookmarks,
                          icon: const Icon(Icons.bookmarks_outlined),
                          label: const Text('Lihat semua bookmark'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.greenTitle,
                            side: const BorderSide(
                              color: AppColors.greenBorder,
                            ),
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _openScan,
                        icon: const Icon(Icons.center_focus_strong_rounded),
                        label: const Text('Scan satwa lagi'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.greenDark,
                          foregroundColor: AppColors.white,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'S' : name.trim()[0].toUpperCase();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.greenDeep.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.greenMint,
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.greenTitle,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.error,
    required this.onRetry,
    required this.onScan,
  });

  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: [
          const Text('🔎', style: TextStyle(fontSize: 34)),
          const SizedBox(height: 10),
          const Text(
            'Belum ada satwa tersimpan',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Simpan hewan dari halaman detail agar muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          if (error != null) ...[
            const SizedBox(height: 10),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.redText, fontSize: 11),
            ),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: onScan,
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Mulai scan'),
            style: TextButton.styleFrom(foregroundColor: AppColors.greenText),
          ),
        ],
      ),
    );
  }
}

class _ScannedAnimalTile extends StatelessWidget {
  const _ScannedAnimalTile({
    required this.name,
    required this.emoji,
    required this.diet,
    required this.savedAt,
    required this.onTap,
  });

  final String name;
  final String emoji;
  final String diet;
  final DateTime savedAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.greenMintSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 25)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$diet · Disimpan ${formatTanggalId(savedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.bookmark_border_rounded,
                color: AppColors.greenText,
                size: 21,
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
