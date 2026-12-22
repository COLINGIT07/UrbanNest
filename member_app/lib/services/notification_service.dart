import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationService with ChangeNotifier {
  int _unreadCount = 0;
  bool _isLoading = false;
  int? _currentUserId;

  int get unreadCount => _unreadCount;
  bool get hasUnread => _unreadCount > 0;
  bool get isLoading => _isLoading;

  Future<void> fetchNotifications(int userId) async {
    if (userId <= 0) {
      clear();
      return;
    }
    _currentUserId = userId;
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final lastRead = prefs.getInt('last_read_notifications_$userId') ?? 0;

      final res = await Supabase.instance.client
          .from('notifications')
          .select('id, created_at')
          .or('user_id.eq.$userId,user_id.is.null');

      if (res is List) {
        int unread = 0;
        for (var n in res) {
          final dtStr = n['created_at']?.toString();
          if (dtStr != null) {
            final dtMs = DateTime.tryParse(dtStr)?.millisecondsSinceEpoch ?? 0;
            if (dtMs > lastRead) unread++;
          }
        }
        _unreadCount = unread;
      }
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAllAsRead(int userId) async {
    if (userId <= 0) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        'last_read_notifications_$userId',
        DateTime.now().millisecondsSinceEpoch,
      );
      _unreadCount = 0;
      notifyListeners();
    } catch (e) {
      debugPrint('Error marking notifications as read: $e');
    }
  }

  void clear() {
    _unreadCount = 0;
    _currentUserId = null;
    _isLoading = false;
    notifyListeners();
  }
}
