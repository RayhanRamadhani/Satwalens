import 'package:flutter/material.dart';

class AppColors {
  // Backgrounds
  static const creamBg = Color(0xFFFAF8F5);
  static const darkCameraBg = Color(0xFF1A2E26);
  static const darkCameraBorder = Color(0xFF2D4A3E);

  // Neutrals & Text
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);
  static const textSlate = Color(0xFF475569);
  static const textBody = Color(0xFF334155);
  static const textDark = Color(0xFF1E293B);
  static const textMuted = Color(0xFF94A3B8);

  static const white = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFF8FAFC);
  static const surfaceMuted = Color(0xFFF1F5F9);
  static const borderLight = Color(0xFFE2E8F0);
  static const borderSlate = Color(0xFFCBD5E1);

  // Brand Greens
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF16A34A);
  static const greenMint = Color(0xFFDCFCE7);
  static const greenMintSoft = Color(0xFFF0FDF4);
  static const greenBorder = Color(0xFF86EFAC);
  static const greenBorderSoft = Color(0xFFBBF7D0);
  static const greenText = Color(0xFF15803D);
  static const greenTitle = Color(0xFF166534);
  static const greenDeep = Color(0xFF14532D);
  static const arGreen = Color(0xFF4ADE80);

  // Yellows
  static const yellowSoft = Color(0xFFFEF9C3);
  static const yellowBadge = Color(0xFFFEF08A);
  static const yellowTile = Color(0xFFFEF3C7);
  static const yellowBorder = Color(0xFFFACC15);
  static const yellowBorderSoft = Color(0xFFFDE047);
  static const yellowTileBorder = Color(0xFFFDE68A);
  static const yellowText = Color(0xFF854D0E);
  static const yellowTileLabel = Color(0xFF92400E);
  static const yellowTileVal = Color(0xFF78350F);

  // Reds (Karnivora)
  static const redSoft = Color(0xFFFEE2E2);
  static const redBorder = Color(0xFFFCA5A5);
  static const redText = Color(0xFFB91C1C);

  // Oranges (Omnivora & Berat)
  static const orangeSoft = Color(0xFFFFEDD5);
  static const orangeBorder = Color(0xFFFDBA74);
  static const orangeTileBorder = Color(0xFFFED7AA);
  static const orangeText = Color(0xFFC2410C);
  static const orangeTileLabel = Color(0xFF9A3412);
  static const orangeTileVal = Color(0xFF7C2D12);

  // Purples (Umur)
  static const purpleSoft = Color(0xFFF3E8FF);
  static const purpleBorder = Color(0xFFE9D5FF);
  static const purpleLabel = Color(0xFF6B21A8);
  static const purpleVal = Color(0xFF581C87);

  // Blues (CTA & Similarity)
  static const blue = Color(0xFF3B82F6);
  static const blueDark = Color(0xFF1D4ED8);
  static const skyText = Color(0xFF0284C7);
  static const skySoft = Color(0xFFE0F2FE);
  static const skyBorder = Color(0xFF7DD3FC);

  // Pink
  static const pinkSoft = Color(0xFFFCE7F3);
  static const pinkBorder = Color(0xFFF9A8D4);
}

class DietStyle {
  const DietStyle({
    required this.emoji,
    required this.label,
    required this.longLabel,
    required this.bg,
    required this.border,
    required this.text,
  });

  final String emoji;
  final String label;
  final String longLabel;
  final Color bg;
  final Color border;
  final Color text;

  static DietStyle of(String? diet) => switch (diet) {
        'Herbivora' => const DietStyle(
            emoji: '🌿',
            label: 'Herbivora',
            longLabel: 'Herbivora (Pemakan Tumbuhan)',
            bg: AppColors.greenMint,
            border: AppColors.greenBorder,
            text: AppColors.greenText,
          ),
        'Karnivora' => const DietStyle(
            emoji: '🥩',
            label: 'Karnivora',
            longLabel: 'Karnivora (Pemakan Daging)',
            bg: AppColors.redSoft,
            border: AppColors.redBorder,
            text: AppColors.redText,
          ),
        'Omnivora' => const DietStyle(
            emoji: '🍽️',
            label: 'Omnivora',
            longLabel: 'Omnivora (Pemakan Segala)',
            bg: AppColors.orangeSoft,
            border: AppColors.orangeBorder,
            text: AppColors.orangeText,
          ),
        _ => const DietStyle(
            emoji: '🐾',
            label: 'Tidak diketahui',
            longLabel: 'Jenis makanan belum diketahui',
            bg: AppColors.surfaceMuted,
            border: AppColors.borderSlate,
            text: AppColors.textSlate,
          ),
      };
}

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.creamBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.green,
          surface: AppColors.creamBg,
        ),
        fontFamily: 'Inter',
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          headlineMedium: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          bodyMedium: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: AppColors.textBody,
          ),
        ),
      );
}
