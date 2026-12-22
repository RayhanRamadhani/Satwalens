import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/tts_service.dart';
import '../../../bookmark/presentation/cubit/bookmark_cubit.dart';
import '../../../bookmark/presentation/cubit/bookmark_state.dart';
import '../../data/animal_info_repository.dart';
import '../../domain/animal_info.dart';

class AnimalDetailPage extends StatefulWidget {
  const AnimalDetailPage({
    super.key,
    required this.info,
    this.confidence = 0.94,
  });

  final AnimalInfo info;
  final double confidence;

  @override
  State<AnimalDetailPage> createState() => _AnimalDetailPageState();
}

class _AnimalDetailPageState extends State<AnimalDetailPage> {
  late final TtsService _tts;
  late final BookmarkCubit _bookmarks;
  bool _bookmarkBusy = false;

  @override
  void initState() {
    super.initState();
    _tts = sl<TtsService>();
    _bookmarks = sl<BookmarkCubit>();
    _bookmarks.ensureLoaded();
    _tts.speak(widget.info.narration);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _toggleBookmark(bool saved) async {
    if (_bookmarkBusy) return;
    setState(() => _bookmarkBusy = true);
    try {
      if (saved) {
        await _bookmarks.remove(widget.info.key);
        _showSnack('Bookmark dihapus.');
      } else {
        await _bookmarks.add(widget.info.key);
        _showSnack('Ditambahkan ke bookmark.');
      }
    } on ApiException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack('Gagal memperbarui bookmark. Coba lagi.');
    } finally {
      if (mounted) setState(() => _bookmarkBusy = false);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final repo = sl<AnimalInfoRepository>();
    final diet = DietStyle.of(info.diet);

    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Nav Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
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
                          '⬅ Tutup',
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
                        'Detail Satwa AI',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 96,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: BlocBuilder<BookmarkCubit, BookmarkState>(
                        bloc: _bookmarks,
                        builder: (context, state) {
                          final saved = state.contains(info.key);
                          return IconButton(
                            tooltip: saved
                                ? 'Hapus dari bookmark'
                                : 'Simpan ke bookmark',
                            onPressed: _bookmarkBusy
                                ? null
                                : () => _toggleBookmark(saved),
                            style: IconButton.styleFrom(
                              backgroundColor: saved
                                  ? AppColors.greenMint
                                  : AppColors.white,
                              foregroundColor: saved
                                  ? AppColors.greenTitle
                                  : AppColors.textSlate,
                              side: const BorderSide(
                                color: AppColors.borderLight,
                                width: 1.5,
                              ),
                            ),
                            icon: Icon(
                              saved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Animal Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: AppColors.borderLight,
                          width: 2.0,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: AppColors.yellowSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.yellowBorderSoft,
                                    width: 2.0,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    info.emoji,
                                    style: const TextStyle(fontSize: 36),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      info.nameId,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if (info.scientificName.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        info.scientificName,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: diet.bg,
                                        borderRadius: BorderRadius.circular(13),
                                        border: Border.all(color: diet.border),
                                      ),
                                      child: Text(
                                        '${diet.emoji} ${diet.longLabel}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: diet.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          // Quote Box
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLight,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Text(
                              info.funFact.isNotEmpty
                                  ? info.funFact
                                  : '${info.nameId} adalah hewan ${info.diet.toLowerCase()} yang makanannya ${info.mainFood}.',
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.4,
                                color: AppColors.textBody,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // TTS Narration Box
                    ValueListenableBuilder<bool>(
                      valueListenable: _tts.isSpeaking,
                      builder: (context, speaking, _) {
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: speaking
                                ? AppColors.greenMint
                                : AppColors.greenMintSoft,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: speaking
                                  ? AppColors.green
                                  : AppColors.greenBorderSoft,
                              width: speaking ? 2.2 : 1.8,
                            ),
                            boxShadow: speaking
                                ? [
                                    BoxShadow(
                                      color: AppColors.green
                                          .withValues(alpha: 0.30),
                                      blurRadius: 18,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : const [],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    '🗣️ Cerita Suara Ramah Anak:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.greenTitle,
                                    ),
                                  ),
                                  if (speaking)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.green
                                            .withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        '🔊 Dibacakan…',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.greenTitle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              _GlowingNarrationText(
                                text: info.narration,
                                speaking: speaking,
                                speechRange: _tts.speechRange,
                              ),
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: () {
                                  if (speaking) {
                                    _tts.stop();
                                  } else {
                                    _tts.speak(info.narration);
                                  }
                                },
                                child: Container(
                                  height: 30,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: speaking
                                        ? AppColors.orangeText
                                        : AppColors.green,
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: speaking
                                          ? AppColors.orangeTileLabel
                                          : AppColors.greenDark,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        speaking
                                            ? '⏹ Hentikan Suara'
                                            : '▶ Putar Ulang Suara',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    // 2x2 Fact Tiles
                    Row(
                      children: [
                        Expanded(
                          child: _FactTile(
                            label: '🥕 Makanan Favorit',
                            value: info.mainFood,
                            bg: AppColors.yellowTile,
                            border: AppColors.yellowTileBorder,
                            labelColor: AppColors.yellowTileLabel,
                            valueColor: AppColors.yellowTileVal,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _FactTile(
                            label: '🏡 Habitat Alami',
                            value: info.habitat,
                            bg: AppColors.greenMint,
                            border: AppColors.greenBorderSoft,
                            labelColor: AppColors.greenTitle,
                            valueColor: AppColors.greenDeep,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _FactTile(
                            label: '⏳ Rata-rata Umur',
                            value: info.lifespan,
                            bg: AppColors.purpleSoft,
                            border: AppColors.purpleBorder,
                            labelColor: AppColors.purpleLabel,
                            valueColor: AppColors.purpleVal,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _FactTile(
                            label: '⚖️ Berat Badan',
                            value: info.weight,
                            bg: AppColors.orangeSoft,
                            border: AppColors.orangeTileBorder,
                            labelColor: AppColors.orangeTileLabel,
                            valueColor: AppColors.orangeTileVal,
                          ),
                        ),
                      ],
                    ),

                    // Hewan Serupa Section
                    if (info.similar.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        '${diet.emoji} Hewan Serupa (Sama-sama ${diet.label}):',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Rekomendasi AI berdasarkan jenis makanan & taksonomi:',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (var i = 0; i < info.similar.length; i++) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(
                              child: _SimilarCard(
                                sim: info.similar[i],
                                repo: repo,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Bookmark Sticky Button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
              child: BlocBuilder<BookmarkCubit, BookmarkState>(
                bloc: _bookmarks,
                builder: (context, state) {
                  final saved = state.contains(info.key);
                  return GestureDetector(
                    onTap: _bookmarkBusy
                        ? null
                        : () => _toggleBookmark(saved),
                    child: Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(
                        color: saved ? AppColors.redText : AppColors.blue,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: saved
                              ? AppColors.redBorder
                              : AppColors.blueDark,
                          width: 2.0,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          saved
                              ? 'Hapus dari Bookmark'
                              : '⭐ Simpan ke Bookmark',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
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

class _FactTile extends StatelessWidget {
  const _FactTile({
    required this.label,
    required this.value,
    required this.bg,
    required this.border,
    required this.labelColor,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color bg;
  final Color border;
  final Color labelColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: labelColor,
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SimilarCard extends StatelessWidget {
  const _SimilarCard({required this.sim, required this.repo});

  final SimilarAnimal sim;
  final AnimalInfoRepository repo;

  @override
  Widget build(BuildContext context) {
    final target = repo.lookup(sim.key);
    if (target == null) return const SizedBox.shrink();
    final diet = DietStyle.of(target.diet);

    return GestureDetector(
      onTap: () {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => AnimalDetailPage(
              info: target,
              confidence: sim.score / 100.0,
            ),
          ),
        );
      },
      child: Container(
        height: 120,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderLight, width: 2.0),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(target.emoji, style: const TextStyle(fontSize: 26)),
            Text(
              target.nameId,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              diet.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: diet.text,
              ),
            ),
            Text(
              '${sim.score}% Mirip',
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.skyText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowingNarrationText extends StatelessWidget {
  const _GlowingNarrationText({
    required this.text,
    required this.speaking,
    required this.speechRange,
  });

  final String text;
  final bool speaking;
  final ValueNotifier<({int start, int end})?> speechRange;

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontSize: 12,
      height: 1.45,
      color: speaking ? AppColors.greenDeep : AppColors.textDark,
      shadows: speaking
          ? [
              Shadow(
                color: AppColors.arGreen.withValues(alpha: 0.60),
                blurRadius: 10,
              ),
            ]
          : null,
    );

    if (!speaking) {
      return Text(text, style: baseStyle);
    }

    return ValueListenableBuilder<({int start, int end})?>(
      valueListenable: speechRange,
      builder: (context, range, _) {
        if (range == null) {
          return Text(text, style: baseStyle);
        }

        final offset = text.startsWith('“') ? 1 : 0;
        final s = (range.start + offset).clamp(0, text.length);
        final e = (range.end + offset).clamp(s, text.length);

        return Text.rich(
          TextSpan(
            style: baseStyle,
            children: [
              if (s > 0) TextSpan(text: text.substring(0, s)),
              if (e > s)
                TextSpan(
                  text: text.substring(s, e),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.greenTitle,
                    backgroundColor: AppColors.yellowSoft,
                    shadows: [
                      Shadow(
                        color: AppColors.green.withValues(alpha: 0.55),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
              if (e < text.length) TextSpan(text: text.substring(e)),
            ],
          ),
        );
      },
    );
  }
}
