import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../scan/presentation/pages/animal_detail_page.dart';
import '../../../scan/presentation/pages/live_camera_page.dart';
import '../../domain/bookmark.dart';
import '../cubit/bookmark_cubit.dart';
import '../cubit/bookmark_state.dart';

class BookmarksPage extends StatefulWidget {
  const BookmarksPage({super.key});

  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  String _selectedFilter = 'Semua';
  late final BookmarkCubit _bookmarks;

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
  void initState() {
    super.initState();
    _bookmarks = sl<BookmarkCubit>()..ensureLoaded();
  }

  Future<void> _remove(BookmarkModel item) async {
    final name = item.info?.nameId ?? item.animalKey;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus $name?'),
        content: Text('$name akan dihapus dari bookmark.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.redText),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _bookmarks.remove(item.animalKey);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Bookmark dihapus.')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menghapus bookmark. Coba lagi.')),
        );
      }
    }
  }

  void _openDetail(BookmarkModel item) {
    if (item.info == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnimalDetailPage(info: item.info!, confidence: 1.0),
      ),
    );
  }

  void _openScan() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LiveCameraPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: SafeArea(
        child: BlocBuilder<BookmarkCubit, BookmarkState>(
          bloc: _bookmarks,
          builder: (context, state) {
            final filtered = state.items.where((item) {
              if (_selectedFilter == 'Semua') return true;
              return item.info?.diet == _selectedFilter;
            }).toList();

            return Column(
              children: [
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
                Expanded(child: _buildContent(state, filtered)),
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
                            onTap: _openScan,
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

  Widget _buildContent(BookmarkState state, List<BookmarkModel> filtered) {
    if (state.loading && !state.loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _bookmarks.load(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 16),
          children: [
            const Icon(
              Icons.bookmark_border_rounded,
              size: 62,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 14),
            const Text(
              'Belum ada hewan yang disimpan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ketuk ikon bookmark di halaman detail hewan untuk menyimpannya.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
            if (state.error != null) ...[
              const SizedBox(height: 14),
              Text(
                state.error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.redText,
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: () => _bookmarks.load(force: true),
                  child: const Text('Coba lagi'),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _bookmarks.load(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(28, 56, 28, 16),
          children: const [
            Icon(
              Icons.filter_alt_off_outlined,
              size: 56,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 12),
            Text(
              'Belum ada hewan dengan jenis makanan ini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _bookmarks.load(force: true),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        physics: const AlwaysScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 167 / 162,
        ),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final item = filtered[index];
          final info = item.info;
          return _SavedAnimalCard(
            animalKey: item.animalKey,
            name: info?.nameId ?? item.animalKey,
            emoji: info?.emoji ?? '🐾',
            diet: info?.diet ?? '-',
            savedAt: item.createdAt,
            avatarBg: _avatarBg(item.animalKey),
            avatarBorder: _avatarBorder(item.animalKey),
            onTap: () => _openDetail(item),
            onDelete: () => _remove(item),
          );
        },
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
          border: Border.all(color: activeBorder, width: selected ? 2.0 : 1.5),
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

class _SavedAnimalCard extends StatelessWidget {
  const _SavedAnimalCard({
    required this.animalKey,
    required this.name,
    required this.emoji,
    required this.diet,
    required this.savedAt,
    required this.avatarBg,
    required this.avatarBorder,
    required this.onTap,
    required this.onDelete,
  });

  final String animalKey;
  final String name;
  final String emoji;
  final String diet;
  final DateTime savedAt;
  final Color avatarBg;
  final Color avatarBorder;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  String get _shortDate {
    if (savedAt.millisecondsSinceEpoch == 0) return '-';
    final local = savedAt.toLocal();
    return '${local.day}/${local.month}';
  }

  @override
  Widget build(BuildContext context) {
    final dietStyle = DietStyle.of(diet);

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
                      child: Text(emoji, style: const TextStyle(fontSize: 32)),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  name,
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
                    Flexible(
                      child: Container(
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: dietStyle.bg,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: Text(
                            '${dietStyle.emoji} ${dietStyle.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: dietStyle.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _shortDate,
                      style: const TextStyle(
                        fontSize: 9.5,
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
