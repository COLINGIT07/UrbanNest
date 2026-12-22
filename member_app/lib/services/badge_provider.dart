import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BadgeProvider with ChangeNotifier, WidgetsBindingObserver {
  final SupabaseClient _client = Supabase.instance.client;

  int _unreadMessages = 0;
  int _unreadNotifications = 0;
  int _unseenOrders = 0;
  int _cartCount = 0;
  int _unclaimedRewards = 0;

  int? _currentUserId;
  int? _loadedSeenUserId;
  final Map<int, DateTime> _localSeenOrders = {};
  final List<RealtimeChannel> _channels = [];

  int get unreadMessages => _unreadMessages;
  int get unreadNotifications => _unreadNotifications;
  int get unseenOrders => _unseenOrders;
  int get cartCount => _cartCount;
  int get unclaimedRewards => _unclaimedRewards;

  bool get hasUnreadMessages => _unreadMessages > 0;
  bool get hasUnreadNotifications => _unreadNotifications > 0;
  bool get hasUnseenOrders => _unseenOrders > 0;
  bool get hasCartItems => _cartCount > 0;
  bool get hasUnclaimedRewards => _unclaimedRewards > 0;

  BadgeProvider() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _currentUserId != null) {
      refreshBadges();
    }
  }

  void setUser(int? userId) {
    if (_currentUserId == userId) return;
    _currentUserId = userId;
    _loadedSeenUserId = null;
    _localSeenOrders.clear();
    _unsubscribeRealtime();

    if (userId != null && userId > 0) {
      refreshBadges();
      _subscribeRealtime(userId);
    } else {
      clear();
    }
  }

  Future<void> _ensureLocalSeenLoaded(int userId) async {
    if (_loadedSeenUserId == userId) return;
    _loadedSeenUserId = userId;
    _localSeenOrders.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('seen_orders_user_$userId');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            final id = int.tryParse(k.toString());
            final dt = DateTime.tryParse(v.toString())?.toUtc();
            if (id != null && dt != null) {
              _localSeenOrders[id] = dt;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Failed to load local seen orders: $e');
    }
  }

  Future<void> _persistLocalSeenOrders(int userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = <String, String>{};
      _localSeenOrders.forEach((k, v) {
        map[k.toString()] = v.toUtc().toIso8601String();
      });
      await prefs.setString('seen_orders_user_$userId', jsonEncode(map));
    } catch (e) {
      debugPrint('Failed to persist local seen orders: $e');
    }
  }

  bool isOrderUnseen(Map o) {
    final String? updatedAtStr = (o['updated_at'] ?? o['created_at'])?.toString();
    if (updatedAtStr == null || updatedAtStr.isEmpty) return false;
    final updatedAt = DateTime.tryParse(updatedAtStr)?.toUtc();
    if (updatedAt == null) return false;

    final int? orderId = (o['id'] as num?)?.toInt();
    final DateTime? localSeenAt = orderId != null ? _localSeenOrders[orderId] : null;
    final DateTime? serverSeenAt = DateTime.tryParse((o['member_seen_at'] ?? '').toString())?.toUtc();

    DateTime? effectiveSeenAt;
    if (localSeenAt != null && serverSeenAt != null) {
      effectiveSeenAt = localSeenAt.isAfter(serverSeenAt) ? localSeenAt : serverSeenAt;
    } else {
      effectiveSeenAt = localSeenAt ?? serverSeenAt;
    }

    if (effectiveSeenAt == null) return true;
    return updatedAt.isAfter(effectiveSeenAt);
  }

  Future<void> markOrderSeen(int orderId, {String? updatedAtStr}) async {
    final userId = _currentUserId;
    final nowUtc = DateTime.now().toUtc();
    final parsedUpdated = updatedAtStr != null ? DateTime.tryParse(updatedAtStr)?.toUtc() : null;
    final seenAt = (parsedUpdated != null && parsedUpdated.isAfter(nowUtc)) ? parsedUpdated : nowUtc;

    if (userId != null && userId > 0) {
      await _ensureLocalSeenLoaded(userId);
      final prev = _localSeenOrders[orderId];
      if (prev == null || seenAt.isAfter(prev)) {
        _localSeenOrders[orderId] = seenAt;
        await _persistLocalSeenOrders(userId);
      }
      if (_unseenOrders > 0) {
        _unseenOrders = _unseenOrders - 1;
      }
      notifyListeners();
    }

    try {
      await _client.rpc('mark_order_seen', params: {'p_order_id': orderId});
    } catch (_) {
      try {
        await _client
            .from('orders')
            .update({'member_seen_at': seenAt.toIso8601String()})
            .eq('id', orderId);
      } catch (_) {}
    }

    await refreshBadges();
  }

  void updateCartCount(int count) {
    if (_cartCount != count) {
      _cartCount = count;
      notifyListeners();
    }
  }

  void notifyNewOrder() {
    if (_unseenOrders == 0) {
      _unseenOrders = 1;
      notifyListeners();
    }
  }

  void _subscribeRealtime(int userId) {
    _unsubscribeRealtime();
    try {
      final msgChannel = _client
          .channel('public:messages:badge_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'messages',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'thread_user_id',
              value: userId,
            ),
            callback: (_) => refreshBadges(),
          )
          .subscribe();
      _channels.add(msgChannel);

      final notifChannel = _client
          .channel('public:notifications:badge_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => refreshBadges(),
          )
          .subscribe();
      _channels.add(notifChannel);

      final ordersChannel = _client
          .channel('public:orders:badge_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => refreshBadges(),
          )
          .subscribe();
      _channels.add(ordersChannel);

      final cartChannel = _client
          .channel('public:cart:badge_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'cart',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => refreshBadges(),
          )
          .subscribe();
      _channels.add(cartChannel);

      final claimedRewardsChannel = _client
          .channel('public:claimed_rewards:badge_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'claimed_rewards',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => refreshBadges(),
          )
          .subscribe();
      _channels.add(claimedRewardsChannel);
    } catch (e) {
      debugPrint('Error subscribing to badge realtime: $e');
    }
  }

  void _unsubscribeRealtime() {
    for (var ch in _channels) {
      _client.removeChannel(ch);
    }
    _channels.clear();
  }

  Future<void> refreshBadges() async {
    if (_currentUserId == null || _currentUserId! <= 0) return;

    try {
      await _ensureLocalSeenLoaded(_currentUserId!);
      int giftsToClaim = 0;

      // 1. Fetch member badges via RPC
      final res = await _client.rpc('get_member_badges', params: {
        'p_user_id': _currentUserId,
      });

      debugPrint('RAW get_member_badges JSON for user $_currentUserId: $res');

      if (res is Map) {
        _unreadMessages = (res['messages'] as num?)?.toInt() ?? 0;
        _unreadNotifications = (res['notifications'] as num?)?.toInt() ?? 0;
        _unseenOrders = (res['orders'] as num?)?.toInt() ?? 0;
        giftsToClaim = (res['gifts_to_claim'] as num?)?.toInt() ?? 0;
      }

      // Compute unread notifications directly to ensure accuracy
      try {
        final notifRes = await _client
            .from('notifications')
            .select('id')
            .or('user_id.eq.$_currentUserId,user_id.is.null')
            .eq('is_read', false);
        if (notifRes is List) {
          _unreadNotifications = notifRes.length;
        }
      } catch (e) {
        debugPrint('Could not load unread notifications directly: $e');
      }

      // Compute unseen orders directly so both local seen overrides and
      // newly placed orders stay in sync with the My Orders list.
      try {
        final orderRows = await _client
            .from('orders')
            .select('id, created_at, updated_at, member_seen_at')
            .eq('user_id', _currentUserId!);
        if (orderRows is List) {
          _unseenOrders = orderRows.where((row) => isOrderUnseen(Map.from(row as Map))).length;
        }
      } catch (e) {
        debugPrint('Could not load unseen orders directly: $e');
      }

      // 2. Fetch cart count
      final cartRes = await _client
          .from('cart')
          .select('quantity')
          .eq('user_id', _currentUserId!);

      int totalCart = 0;
      if (cartRes is List) {
        for (var item in cartRes) {
          totalCart += (item['quantity'] as num?)?.toInt() ?? 1;
        }
      }
      _cartCount = totalCart;

      // 3. Fetch unclaimed Upgrade Vouchers count (Excludes all birthday gift codes)
      final countRes = await _client
          .from('order_items')
          .select('quantity, orders!inner(user_id, status)')
          .eq('orders.user_id', _currentUserId!)
          .neq('orders.status', 'cancelled');

      int totalPurchased = 0;
      if (countRes is List) {
        for (var row in countRes) {
          totalPurchased += (row['quantity'] as num?)?.toInt() ?? 1;
        }
      }

      int tierIndex = 0;
      if (totalPurchased >= 30) {
        tierIndex = 3;
      } else if (totalPurchased >= 15) {
        tierIndex = 2;
      } else if (totalPurchased >= 5) {
        tierIndex = 1;
      }

      const Map<int, List<String>> voucherCodesForTier = {
        0: ['SEEKER10'],
        1: ['SEEKER10', 'EXPLORER20', 'SHIPFREE'],
        2: ['SEEKER10', 'EXPLORER20', 'SHIPFREE', 'PIONEER50', 'PIONEERSHIP'],
        3: ['SEEKER10', 'EXPLORER20', 'SHIPFREE', 'PIONEER50', 'PIONEERSHIP', 'MASTER80', 'MASTER100'],
      };

      final unlockedVouchers = voucherCodesForTier[tierIndex] ?? voucherCodesForTier[0]!;

      final claimedRes = await _client
          .from('claimed_rewards')
          .select('reward_code')
          .eq('user_id', _currentUserId!);

      final claimedSet = <String>{};
      if (claimedRes is List) {
        for (var row in claimedRes) {
          final code = row['reward_code']?.toString();
          if (code != null) claimedSet.add(code);
        }
      }

      int unclaimedVouchers = unlockedVouchers.where((code) => !claimedSet.contains(code)).length;

      _unclaimedRewards = giftsToClaim + unclaimedVouchers;

      notifyListeners();
    } catch (e) {
      debugPrint('Error refreshing badges: $e');
    }
  }

  void clear() {
    _unsubscribeRealtime();
    _currentUserId = null;
    _loadedSeenUserId = null;
    _localSeenOrders.clear();
    _unreadMessages = 0;
    _unreadNotifications = 0;
    _unseenOrders = 0;
    _cartCount = 0;
    _unclaimedRewards = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unsubscribeRealtime();
    super.dispose();
  }
}
