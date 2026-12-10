import 'package:flutter/material.dart';

import '../../../../core/di.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../scan/data/animal_info_repository.dart';
import '../../../scan/presentation/pages/animal_detail_page.dart';
import '../../../scan/presentation/pages/collection_page.dart';
import '../../../scan/presentation/pages/live_camera_page.dart';
import 'login_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.name, required this.email, super.key});

  final String name;
  final String email;

  Future<void> _logout(BuildContext context) async {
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
    if (shouldLogout != true || !context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  void _openCollection(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CollectionPage()));
  }

  @override
  Widget build(BuildContext context) {
    final repository = sl<AnimalInfoRepository>();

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
                    tooltip: 'Keluar',
                    onPressed: () => _logout(context),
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
              child: AnimatedBuilder(
                animation: repository,
                builder: (context, _) {
                  final collected = repository.collectedAnimals;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      _buildIdentityCard(),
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
                            onPressed: () => _openCollection(context),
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
                      if (collected.isEmpty)
                        _buildEmptyState(context)
                      else
                        ...collected.map(
                          (animal) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ScannedAnimalTile(
                              name: animal.info.nameId,
                              emoji: animal.info.emoji,
                              diet: animal.info.diet,
                              confidence: animal.confidence,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AnimalDetailPage(
                                    info: animal.info,
                                    confidence: animal.confidence,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (collected.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => _openCollection(context),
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
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const LiveCameraPage(),
                          ),
                        ),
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

  Widget _buildIdentityCard() {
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

  Widget _buildEmptyState(BuildContext context) {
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
            'Hasil scan yang dikenali akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LiveCameraPage()),
            ),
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
    required this.confidence,
    required this.onTap,
  });

  final String name;
  final String emoji;
  final String diet;
  final double confidence;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percentage = (confidence * 100).round();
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
                      '$diet · $percentage% yakin',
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
