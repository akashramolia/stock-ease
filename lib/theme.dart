import 'package:flutter/material.dart';

/// All colours of the app in one place.
class AppColors {
  static const primary = Color(0xFF4B2FBF);
  static const primaryDark = Color(0xFF2A1873);
  static const primaryLight = Color(0xFF7B5CFA);
  static const gold = Color(0xFFF2B33D);
  static const goldLight = Color(0xFFFFE2A6);

  static const green = Color(0xFF16A86B);
  static const greenSoft = Color(0xFFE3F7EE);
  static const red = Color(0xFFE0474C);
  static const redSoft = Color(0xFFFDE8E9);
  static const orange = Color(0xFFF08A24);
  static const orangeSoft = Color(0xFFFFF1E3);
  static const blue = Color(0xFF2F7BEA);
  static const blueSoft = Color(0xFFE6F0FE);
  static const purpleSoft = Color(0xFFEFEAFF);

  static const bg = Color(0xFFF4F5FB);
  static const card = Colors.white;
  static const text = Color(0xFF1C1B33);
  static const textSoft = Color(0xFF6E6D8A);
  static const border = Color(0xFFE6E6F0);

  static const headerGradient = LinearGradient(
    colors: [primaryDark, primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const goldGradient = LinearGradient(
    colors: [Color(0xFFF7C35C), Color(0xFFE59A1E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const greenGradient = LinearGradient(
    colors: [Color(0xFF22C483), Color(0xFF0E8A57)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const redGradient = LinearGradient(
    colors: [Color(0xFFF2676B), Color(0xFFC72F35)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const blueGradient = LinearGradient(
    colors: [Color(0xFF5B9BFF), Color(0xFF1F5FCC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Colours used for item avatars.
  static const itemColors = [
    Color(0xFF6C4CF1),
    Color(0xFF16A86B),
    Color(0xFFF08A24),
    Color(0xFF2F7BEA),
    Color(0xFFE0474C),
    Color(0xFF0FA3B1),
    Color(0xFFD9468F),
    Color(0xFF8A6A1F),
  ];

  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: const Color(0xFF2A1873).withValues(alpha: 0.07),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Poppins',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.gold,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: AppColors.textSoft),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.red, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: AppColors.primary, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentTextStyle: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      side: const BorderSide(color: AppColors.border),
      backgroundColor: Colors.white,
      selectedColor: AppColors.primary,
      labelStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
  );
}
