import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_palettes.dart';

class ThemeProvider with ChangeNotifier {
  AppPalette _palette = AppPalettes.darkPalettes.first;
  bool _pushNotifications = true;
  int? _currentUserId;
  RealtimeChannel? _preferencesChannel;

  AppPalette get palette => _palette;
  bool get isDarkMode => _palette.isDark;
  bool get pushNotifications => _pushNotifications;

  String _cacheKey(int userId) => 'theme_palette_user_$userId';

  Future<void> loadUserTheme(int? userId) async {
    if (_currentUserId == userId) return;
    _currentUserId = userId;
    _clearPreferencesChannel();

    if (userId == null || userId <= 0) {
      _palette = AppPalettes.darkPalettes.first;
      _pushNotifications = true;
      notifyListeners();
      return;
    }

    final cachedPalette = await SharedPreferences.getInstance()
        .then((prefs) => prefs.getString(_cacheKey(userId)));
    if (_currentUserId != userId) return;

    _palette = AppPalettes.getByName(cachedPalette ?? 'Classic Gold');
    try {
      final row = await Supabase.instance.client
          .from('user_preferences')
          .select('theme_palette, push_notifications')
          .eq('user_id', userId)
          .maybeSingle();
      if (_currentUserId != userId) return;

      final databasePalette = row?['theme_palette']?.toString();
      if (databasePalette != null && databasePalette.isNotEmpty) {
        _palette = AppPalettes.getByName(databasePalette);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey(userId), databasePalette);
      }
      _pushNotifications = row?['push_notifications'] as bool? ?? true;

      _preferencesChannel = Supabase.instance.client
          .channel('theme-preferences-$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'user_preferences',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              final record = payload.newRecord;
              if (record.isEmpty || _currentUserId != userId) return;
              final name = (record['theme_palette'] ?? 'Classic Gold').toString();
              _palette = AppPalettes.getByName(name);
              _pushNotifications = record['push_notifications'] as bool? ?? true;
              SharedPreferences.getInstance().then(
                (prefs) => prefs.setString(_cacheKey(userId), name),
              );
              notifyListeners();
            },
          )
          .subscribe();
    } catch (error) {
      debugPrint('Unable to load account theme preference: $error');
      _pushNotifications = true;
    }
    notifyListeners();
  }

  Future<void> setPalette(AppPalette palette) async {
    _palette = palette;
    notifyListeners();
    final userId = _currentUserId;
    if (userId == null || userId <= 0) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey(userId), palette.name);
    try {
      await Supabase.instance.client.from('user_preferences').upsert({
        'user_id': userId,
        'theme_palette': palette.name,
      }, onConflict: 'user_id');
    } catch (error) {
      debugPrint('Unable to sync account theme preference: $error');
    }
  }

  void _clearPreferencesChannel() {
    final channel = _preferencesChannel;
    _preferencesChannel = null;
    if (channel != null) {
      Supabase.instance.client.removeChannel(channel);
    }
  }

  @override
  void dispose() {
    _clearPreferencesChannel();
    super.dispose();
  }

  Future<void> togglePushNotifications(bool val) async {
    _pushNotifications = val;
    notifyListeners();
    final userId = _currentUserId;
    if (userId == null || userId <= 0) return;
    try {
      await Supabase.instance.client.from('user_preferences').upsert({
        'user_id': userId,
        'push_notifications': val,
      }, onConflict: 'user_id');
    } catch (error) {
      debugPrint('Unable to sync push notification preference: $error');
    }
  }

  ThemeData getThemeData() {
    return ThemeData(
      brightness: _palette.brightness,
      primaryColor: _palette.accent,
      scaffoldBackgroundColor: _palette.background,
      cardColor: _palette.surface,
      colorScheme: ColorScheme(
        brightness: _palette.brightness,
        primary: _palette.accent,
        onPrimary: _palette.onAccent,
        secondary: _palette.accent,
        onSecondary: _palette.onAccent,
        surface: _palette.surface,
        onSurface: _palette.textPrimary,
        error: Colors.redAccent,
        onError: Colors.white,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(
        _palette.isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
      ).apply(
        bodyColor: _palette.textPrimary,
        displayColor: _palette.textPrimary,
        fontFamilyFallback: const ['Noto Sans SC', 'sans-serif'],
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: _palette.textMuted),
        labelStyle: TextStyle(color: _palette.textMuted),
        floatingLabelStyle: TextStyle(color: _palette.accent),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: _palette.accent,
        selectionColor: _palette.accent.withOpacity(0.3),
        selectionHandleColor: _palette.accent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _palette.background,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: _palette.accent),
        titleTextStyle: TextStyle(
          color: _palette.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _palette.accent,
          foregroundColor: _palette.onAccent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        ),
      ),
      extensions: [
        AppThemeColors(
          surface: _palette.surface,
          border: _palette.border,
          textMuted: _palette.textMuted,
          accent: _palette.accent,
          onAccent: _palette.onAccent,
        ),
      ],
    );
  }
}
