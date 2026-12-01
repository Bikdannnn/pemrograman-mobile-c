import 'package:flutter/material.dart';

/// Design System FoodView Modern:
/// - Latar bersih sage-white (`#F7F9F5`) dengan kartu putih (`#FFFFFF`) ber-shadow lembut
/// - Hijau Tua (`#183A1D`) untuk hero header, tab aktif, dan floating nav pill aktif
/// - Hijau Sage Lembut (`#E1EEDD` / `#E9F0E6`) untuk badge, chip aktif, dan wadah ikon
/// - Oranye Hangat (`#FFA447` / `#F0A04B`) untuk CTA utama & aksen interaktif
/// - Peach Lembut (`#FFF0DF`) & Krem (`#FEFBE9`) untuk badge rating, info, dan stat banner
class AppColors {
  static const Color primaryGreen = Color(0xFF183A1D);
  static const Color primaryGreenLight = Color(0xFF234D2A);
  static const Color lightGreenPill = Color(0xFFE1EEDD);
  static const Color softSage = Color(0xFFEAF1E7);
  static const Color greenOnline = Color(0xFF2C8939);

  static const Color primaryOrange = Color(0xFFFFA447);
  static const Color darkOrange = Color(0xFFD9750B);
  static const Color lightOrange = Color(0xFFF4B670);
  static const Color softPeach = Color(0xFFFFF0DF);
  static const Color warmBrown = Color(0xFF8C5319);

  static const Color splashCream = Color(0xFFFEFBE9);
  static const Color creamBorder = Color(0xFFF5E3B8);
  static const Color starYellow = Color(0xFFFFA928);

  static const Color canvasBg = Color(0xFFF7F9F5);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color segmentedBg = Color(0xFFEBEDE9);
  static const Color softSurface = Color(0xFFF3F5F1);

  static const Color componentCanvasGray = Color(0xFFDEDEDE);
  static const Color chipGray = Color(0xFFEFEFEF);
  static const Color disabledButtonGray = Color(0xFFE4E6E2);
  static const Color inputBgGray = Color(0xFFF3F5F1);
  static const Color borderGray = Color(0xFFD8DDD5);

  static const Color textDark = Color(0xFF1B241C);
  static const Color textGray = Color(0xFF7B847C);
  static const Color textMuted = Color(0xFF5D665F);
  static const Color errorRed = Color(0xFFD32F2F);
  static const Color softRed = Color(0xFFFDECEC);

  // Alias agar kompatibel di seluruh komponen
  static const Color accentOrange = primaryOrange;
  static const Color accentOrangeDark = darkOrange;
  static const Color starGold = starYellow;
}

class AppShadows {
  static List<BoxShadow> get card => [
        BoxShadow(
          color: const Color(0xFF183A1D).withAlpha(12),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get floating => [
        BoxShadow(
          color: const Color(0xFF183A1D).withAlpha(24),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get subtle => [
        BoxShadow(
          color: Colors.black.withAlpha(10),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ];
}

class AppTheme {
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryGreen,
      primary: AppColors.primaryGreen,
      secondary: AppColors.primaryOrange,
      surface: AppColors.surfaceWhite,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvasBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.canvasBg,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryOrange,
          foregroundColor: AppColors.textDark,
          disabledBackgroundColor: AppColors.disabledButtonGray,
          disabledForegroundColor: AppColors.textGray,
          elevation: 0,
          minimumSize: const Size(double.infinity, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}
