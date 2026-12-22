import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get current =>
      ThemeController.isDark.value ? dark : light;

  static ThemeData get dark {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0D0D12),
      colorScheme: const ColorScheme.dark(
        surface: Color(0xFF17171F),
        primary: AppColors.purple,
        secondary: Colors.cyanAccent,
      ),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Colors.white70),
        titleLarge: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF17171F),
        elevation: 0,
      ),
    );
  }

  static ThemeData get light {
    const ink = Color(0xFF1B1B25);
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF2F3F7),
      colorScheme: const ColorScheme.light(
        surface: Colors.white,
        primary: AppColors.purple,
        secondary: Color(0xFF00838F),
        onSurface: ink,
      ),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Color(0xB81B1B25)),
        titleLarge: TextStyle(
          color: ink,
          fontWeight: FontWeight.bold,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
      bottomSheetTheme:
          const BottomSheetThemeData(backgroundColor: Colors.white),
    );
  }
}
