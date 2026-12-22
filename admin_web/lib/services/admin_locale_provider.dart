import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminLocaleProvider with ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  AdminLocaleProvider() {
    _loadSavedLocale();
  }

  Future<void> _loadSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString('admin_preferred_locale') ?? 'en';
      if (['en', 'zh', 'ms'].contains(code)) {
        _locale = Locale(code);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading saved admin locale: $e');
    }
  }

  Future<void> setLocale(Locale newLocale) async {
    if (!['en', 'zh', 'ms'].contains(newLocale.languageCode)) return;
    if (_locale == newLocale) return;

    _locale = newLocale;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('admin_preferred_locale', newLocale.languageCode);
    } catch (e) {
      debugPrint('Error persisting admin locale: $e');
    }
  }
}
