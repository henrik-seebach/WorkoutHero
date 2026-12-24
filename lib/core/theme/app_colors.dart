import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hell/Dunkel-Umschaltung. Wird beim Start geladen; nach dem Umschalten
/// baut die App neu auf (siehe Einstellungen).
class ThemeController {
  static const _key = 'dark_mode';
  static final isDark = ValueNotifier<bool>(true);

  /// Ohne eigene Wahl folgt die App dem Handy-Design (hell/dunkel).
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final system = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    isDark.value = prefs.getBool(_key) ?? (system == Brightness.dark);
  }

  static Future<void> setDark(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
    isDark.value = value;
  }
}

/// Zentrale App-Farben. Akzentfarben (Lila, Gold usw.) bleiben in beiden
/// Modi gleich; Hintergründe, Text und einige Akzente wechseln.
class AppColors {
  static bool get _d => ThemeController.isDark.value;

  static const purple = Color(0xFF8E2DE2);

  static Color get bg => _d ? const Color(0xFF0D0D12) : const Color(0xFFF2F3F7);
  static Color get surface => _d ? const Color(0xFF17171F) : Colors.white;

  static const _ink = Color(0xFF1B1B25);
  static Color get text => _d ? Colors.white : _ink;
  static Color get t70 => _d ? Colors.white70 : _ink.withValues(alpha: 0.72);
  static Color get t60 => _d ? Colors.white60 : _ink.withValues(alpha: 0.62);
  static Color get t54 => _d ? Colors.white54 : _ink.withValues(alpha: 0.56);
  static Color get t38 => _d ? Colors.white38 : _ink.withValues(alpha: 0.42);
  static Color get t24 => _d ? Colors.white24 : _ink.withValues(alpha: 0.24);
  static Color get t12 => _d ? Colors.white12 : _ink.withValues(alpha: 0.12);
  static Color get t10 => _d ? Colors.white10 : _ink.withValues(alpha: 0.08);

  static Color get cyan => _d ? Colors.cyanAccent : const Color(0xFF00838F);

  /// Tags von Trainingsplänen: Dark = Lila, Light = Türkis
  static Color get tag => _d ? const Color(0xFFB57BFF) : const Color(0xFF00838F);
  static Color get tagBg => tag.withValues(alpha: _d ? 0.18 : 0.13);

  /// BEISPIEL-Badge: jeweils die andere Akzentfarbe, damit es sich abhebt
  static Color get exampleBadge => _d ? Colors.cyanAccent : purple;
  static Color get green => _d ? Colors.greenAccent : const Color(0xFF2E7D32);
}
