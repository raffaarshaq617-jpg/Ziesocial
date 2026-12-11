import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// State management & persistensi pilihan tema (Terang / Gelap / Ikuti Sistem).
class ThemeViewModel extends ChangeNotifier {
  static const String storageKey = 'app_theme_mode';

  ThemeMode _themeMode = ThemeMode.system;
  bool _isLoaded = false;

  ThemeMode get themeMode => _themeMode;
  bool get isLoaded => _isLoaded;

  String get currentLabel {
    switch (_themeMode) {
      case ThemeMode.light:
        return 'Terang';
      case ThemeMode.dark:
        return 'Gelap';
      case ThemeMode.system:
        return 'Ikuti Sistem';
    }
  }

  /// Memuat pilihan tema tersimpan dari SharedPreferences saat aplikasi dibuka.
  Future<void> loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(storageKey);
      _themeMode = _parseThemeMode(saved);
    } catch (_) {
      _themeMode = ThemeMode.system;
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  /// Mengubah tema dan menyimpannya ke SharedPreferences.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, _serializeThemeMode(mode));
    } catch (_) {
      // Abaikan kegagalan I/O jika berjalan di lingkungan tanpa storage.
    }
  }

  static ThemeMode _parseThemeMode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String _serializeThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
