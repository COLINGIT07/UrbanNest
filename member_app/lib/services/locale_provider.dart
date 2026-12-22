import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LocaleProvider with ChangeNotifier {
  static const _supportedCodes = {'en', 'zh', 'ms'};

  Locale _locale = const Locale('en');
  int? _currentUserId;
  bool _hasLoaded = false;
  RealtimeChannel? _preferencesChannel;

  Locale get locale => _locale;

  String _cacheKey(int userId) => 'preferred_locale_user_$userId';

  String _validCode(String? code) =>
      code != null && _supportedCodes.contains(code) ? code : 'en';

  Future<void> loadUserLocale(int? userId) async {
    if (_hasLoaded && _currentUserId == userId) return;
    _hasLoaded = true;
    _currentUserId = userId;
    _clearPreferencesChannel();

    final prefs = await SharedPreferences.getInstance();
    if (_currentUserId != userId) return;
    if (userId == null || userId <= 0) {
      _locale = Locale(_validCode(prefs.getString('preferred_locale')));
      notifyListeners();
      return;
    }

    final cachedCode = _validCode(prefs.getString(_cacheKey(userId)));
    _locale = Locale(cachedCode);
    try {
      final row = await Supabase.instance.client
          .from('user_preferences')
          .select('preferred_language')
          .eq('user_id', userId)
          .maybeSingle();
      if (_currentUserId != userId) return;

      final databaseCode = row?['preferred_language']?.toString();
      if (databaseCode != null && databaseCode.isNotEmpty) {
        final code = _validCode(databaseCode);
        _locale = Locale(code);
        await prefs.setString(_cacheKey(userId), code);
        await prefs.setString('preferred_locale', code);
      }

      _preferencesChannel = Supabase.instance.client
          .channel('locale-preferences-$userId')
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
              final code = _validCode(record['preferred_language']?.toString());
              _locale = Locale(code);
              SharedPreferences.getInstance().then((cache) async {
                await cache.setString(_cacheKey(userId), code);
                await cache.setString('preferred_locale', code);
              });
              notifyListeners();
            },
          )
          .subscribe();
    } catch (error) {
      debugPrint('Unable to load account language preference: $error');
    }
    notifyListeners();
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

  Future<void> setLocale(Locale newLocale) async {
    final code = newLocale.languageCode;
    if (!_supportedCodes.contains(code)) return;
    final changed = _locale.languageCode != code;
    _locale = Locale(code);
    if (changed) notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('preferred_locale', code);
    final userId = _currentUserId;
    if (userId == null || userId <= 0) return;

    await prefs.setString(_cacheKey(userId), code);
    try {
      await Supabase.instance.client.from('user_preferences').upsert({
        'user_id': userId,
        'preferred_language': code,
      }, onConflict: 'user_id');
    } catch (error) {
      debugPrint('Unable to sync account language preference: $error');
    }
  }
}
