import 'package:flutter/material.dart';

import '../../../../core/di.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/animal_info_repository.dart';
import '../../domain/animal_info.dart';
import 'collection_page.dart';

class AnimalDetailPage extends StatelessWidget {
  const AnimalDetailPage({
    super.key,
    required this.info,
    this.confidence = 0.94,
  });

  final AnimalInfo info;
  final double confidence;

  @override
  Widget build(BuildContext context) {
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
                  const SizedBox(width: 96),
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
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.greenMintSoft,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.greenBorderSoft,
                          width: 1.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '🗣️ Cerita Suara Ramah Anak:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.greenTitle,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            info.narration,
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Membacakan cerita ${info.nameId}…'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            child: Container(
                              height: 30,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: AppColors.green,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(color: AppColors.greenDark),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '▶ Putar Ulang Suara',
                                    style: TextStyle(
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

            // Save to Album Sticky Button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
              child: GestureDetector(
                onTap: () {
                  repo.saveToCollection(info, confidence);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const CollectionPage()),
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.blue,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: AppColors.blueDark,
                      width: 2.0,
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      '⭐ Simpan ke Koleksi',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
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
