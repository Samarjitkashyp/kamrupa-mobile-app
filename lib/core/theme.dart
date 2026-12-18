import 'package:flutter/material.dart';

class KamrupaTheme {
  static const Color fbBlue = Color(0xFF1877F2);
  static const Color fbBlueDark = Color(0xFF166FE5);
  static const Color fbGreen = Color(0xFF42B72A);
  static const Color bgGray = Color(0xFFF0F2F5);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color borderGray = Color(0xFFE4E6EB);
  static const Color inputBorder = Color(0xFFDDDFE2);
  static const Color textPrimary = Color(0xFF050505);
  static const Color textSecondary = Color(0xFF65676B);
  static const Color dangerRed = Color(0xFFE41E3F);

  // Assam-inspired social gradient: Brahmaputra Royal Blue -> Tea-Garden Emerald Teal
  static const Color assamTeal = Color(0xFF0D9488);
  static const Color gamosaRed = Color(0xFFE11D48);
  static const Color mugaGold = Color(0xFFD97706);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF155EEF), Color(0xFF0D9488)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: fbBlue,
        surface: cardBg,
      ),
      scaffoldBackgroundColor: bgGray,
      appBarTheme: const AppBarTheme(
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0.5,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0.6,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderGray, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: fbBlue, width: 1.5),
        ),
      ),
    );
  }
}
