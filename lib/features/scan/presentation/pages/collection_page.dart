import 'package:flutter/material.dart';

import '../../../../core/di.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/animal_info_repository.dart';
import '../../domain/animal_info.dart';
import 'animal_detail_page.dart';

class CollectionPage extends StatefulWidget {
  const CollectionPage({super.key});

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  String _selectedFilter = 'Semua';

  Color _avatarBg(String key) => switch (key) {
        'cat' => AppColors.pinkSoft,
        'chicken' => AppColors.orangeSoft,
        'cow' => AppColors.greenMint,
        'dog' => AppColors.yellowSoft,
        'elephant' => AppColors.skySoft,
        'horse' => AppColors.purpleSoft,
        'sheep' => AppColors.greenMintSoft,
        'spider' => AppColors.redSoft,
        'butterfly' => AppColors.yellowTile,
        _ => AppColors.yellowSoft,
      };

  Color _avatarBorder(String key) => switch (key) {
        'cat' => AppColors.pinkBorder,
        'chicken' => AppColors.orangeBorder,
        'cow' => AppColors.greenBorder,
        'dog' => AppColors.yellowBorderSoft,
        'elephant' => AppColors.skyBorder,
        'horse' => AppColors.purpleBorder,
        'sheep' => AppColors.greenBorderSoft,
        'spider' => AppColors.redBorder,
        'butterfly' => AppColors.yellowTileBorder,
        _ => AppColors.yellowBorderSoft,
      };

  @override
  Widget build(BuildContext context) {
    final repo = sl<AnimalInfoRepository>();

    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: repo,
          builder: (context, _) {
            final allAnimals = repo.allAnimals;
            final filtered = allAnimals.where((a) {
              if (_selectedFilter == 'Semua') return true;
              return a.diet == _selectedFilter;
            }).toList();

            // Sort: unlocked first, then locked
            filtered.sort((a, b) {
              final aUnlocked = repo.isCollected(a.key) ? 0 : 1;
              final bUnlocked = repo.isCollected(b.key) ? 0 : 1;
              return aUnlocked.compareTo(bUnlocked);
            });

            return Column(
              children: [
                // Top Nav Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 96,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.borderLight,
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Text(
                              '⬅ Kembali',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSlate,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Koleksi Satwa',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 96),
                    ],
                  ),
                ),

                // Filter Chips Row
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      _FilterChip(
                        label: 'Semua',
                        selected: _selectedFilter == 'Semua',
                        bg: AppColors.textPrimary,
                        border: AppColors.textPrimary,
                        textColor: AppColors.white,
                        inactiveBg: AppColors.white,
                        inactiveBorder: AppColors.borderLight,
                        inactiveText: AppColors.textSlate,
                        onTap: () => setState(() => _selectedFilter = 'Semua'),
                      ),
                      const SizedBox(width: 6),
                      _FilterChip(
                        label: '🌿 Herbivora',
                        selected: _selectedFilter == 'Herbivora',
                        bg: AppColors.greenMint,
                        border: AppColors.greenBorder,
                        textColor: AppColors.greenText,
                        onTap: () =>
                            setState(() => _selectedFilter = 'Herbivora'),
                      ),
                      const SizedBox(width: 6),
                      _FilterChip(
                        label: '🥩 Karnivora',
                        selected: _selectedFilter == 'Karnivora',
                        bg: AppColors.redSoft,
                        border: AppColors.redBorder,
                        textColor: AppColors.redText,
                        onTap: () =>
                            setState(() => _selectedFilter = 'Karnivora'),
                      ),
                      const SizedBox(width: 6),
                      _FilterChip(
                        label: '🍽️ Omnivora',
                        selected: _selectedFilter == 'Omnivora',
                        bg: AppColors.orangeSoft,
                        border: AppColors.orangeBorder,
                        textColor: AppColors.orangeText,
                        onTap: () =>
                            setState(() => _selectedFilter = 'Omnivora'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 2-Column Grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 167 / 162,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final animal = filtered[index];
                      final collected = repo.collectedAnimals
                          .where((c) => c.info.key == animal.key)
                          .firstOrNull;
                      if (collected == null) {
                        return const _LockedAnimalCard();
                      }
                      return _UnlockedAnimalCard(
                        animal: animal,
                        confidence: collected.confidence,
                        avatarBg: _avatarBg(animal.key),
                        avatarBorder: _avatarBorder(animal.key),
                        onDelete: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text('Hapus ${animal.nameId}?'),
                              content: Text(
                                '${animal.nameId} akan dihapus dari koleksi dan kembali terkunci.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.redText,
                                  ),
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            repo.removeFromCollection(animal.key);
                          }
                        },
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AnimalDetailPage(
                                info: animal,
                                confidence: collected.confidence,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                // Bottom Nav Dock
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: AppColors.borderLight,
                        width: 2.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: const Center(
                                child: Text(
                                  '🔍 Scan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.yellowSoft,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: AppColors.yellowBorder,
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                '⭐ Koleksi',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.yellowText,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.bg,
    required this.border,
    required this.textColor,
    required this.onTap,
    this.inactiveBg,
    this.inactiveBorder,
    this.inactiveText,
  });

  final String label;
  final bool selected;
  final Color bg;
  final Color border;
  final Color textColor;
  final VoidCallback onTap;
  final Color? inactiveBg;
  final Color? inactiveBorder;
  final Color? inactiveText;

  @override
  Widget build(BuildContext context) {
    final activeBg = selected ? bg : (inactiveBg ?? bg.withValues(alpha: 0.6));
    final activeBorder = selected ? border : (inactiveBorder ?? border);
    final activeText = selected ? textColor : (inactiveText ?? textColor);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: activeBg,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: activeBorder,
            width: selected ? 2.0 : 1.5,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: activeText,
            ),
          ),
        ),
      ),
    );
  }
}

class _UnlockedAnimalCard extends StatelessWidget {
  const _UnlockedAnimalCard({
    required this.animal,
    required this.confidence,
    required this.avatarBg,
    required this.avatarBorder,
    required this.onTap,
    required this.onDelete,
  });

  final AnimalInfo animal;
  final double confidence;
  final Color avatarBg;
  final Color avatarBorder;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final diet = DietStyle.of(animal.diet);
    final pct = (confidence * 100).round();

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderLight, width: 2.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: avatarBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: avatarBorder, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        animal.emoji,
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  animal.nameId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      height: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: diet.bg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          '${diet.emoji} ${diet.label}',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: diet.text,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppColors.redSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.redBorder),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  size: 14,
                  color: AppColors.redText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedAnimalCard extends StatelessWidget {
  const _LockedAnimalCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSlate, width: 2.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: AppColors.borderLight,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('❓', style: TextStyle(fontSize: 28)),
              ),
            ),
          ),
          const Spacer(),
          const Text(
            'Belum Terbuka',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Scan untuk membuka!',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
