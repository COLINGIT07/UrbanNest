import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_service.dart';

class RewardsService with ChangeNotifier {
  final ApiService _apiService = ApiService();
  Set<String> _claimedRewards = {};
  List<Map<String, dynamic>> _rewardGifts = [];
  List<Map<String, dynamic>> _claimedTierGifts = [];
  int _totalPurchasedItems = 0;
  bool _isLoading = false;
  bool _isClaiming = false;
  int? _currentUserId;
  RealtimeChannel? _subscription;
  RealtimeChannel? _ordersSubscription;

  Set<String> get claimedRewards => _claimedRewards;
  List<Map<String, dynamic>> get rewardGifts => _rewardGifts;
  List<Map<String, dynamic>> get claimedTierGifts => _claimedTierGifts;
  int get totalPurchasedItems => _totalPurchasedItems;
  bool get isLoading => _isLoading;
  bool get isClaiming => _isClaiming;

  static const Map<int, List<String>> tierRewards = {
    0: ['SEEKER10'],
    1: ['SEEKER10', 'EXPLORER20', 'SHIPFREE'],
    2: [
      'SEEKER10',
      'EXPLORER20',
      'SHIPFREE',
      'PIONEER50',
      'PIONEERSHIP'
    ],
    3: [
      'SEEKER10',
      'EXPLORER20',
      'SHIPFREE',
      'PIONEER50',
      'PIONEERSHIP',
      'MASTER80',
      'MASTER100'
    ],
  };

  int get currentTierIndex {
    if (_totalPurchasedItems >= 30) return 3;
    if (_totalPurchasedItems >= 15) return 2;
    if (_totalPurchasedItems >= 5) return 1;
    return 0;
  }

  List<String> get unlockedRewardCodes {
    final tier = currentTierIndex;
    return tierRewards[tier] ?? tierRewards[0]!;
  }

  int get unclaimedCount {
    if (_currentUserId == null || _currentUserId! <= 0) return 0;
    final unlocked = unlockedRewardCodes;
    int unCode = unlocked.where((code) => !_claimedRewards.contains(code)).length;

    // Check unclaimed gift products for current tier and lower
    final currentTierRank = currentTierIndex + 1; // 1-based tier rank
    final availableGifts = _rewardGifts.where((g) {
      final rank = (g['gift_tier_rank'] as num?)?.toInt() ?? 1;
      if (rank > currentTierRank) return false;
      final claimed = getClaimForTierOrProduct(rank, (g['id'] as num).toInt());
      final status = (claimed?['orders']?['status'] ?? '').toString().toLowerCase();
      return claimed == null || status == 'cancelled';
    }).length;

    return unCode + availableGifts;
  }

  bool get hasUnclaimed => unclaimedCount > 0;

  Map<String, dynamic>? getClaimForTierRank(int tierRank) {
    for (var c in _claimedTierGifts) {
      final orderStatus = (c['orders']?['status'] ?? '').toString().toLowerCase();
      if (orderStatus == 'cancelled') continue;
      final cRank = (c['tier_rank'] as num?)?.toInt();
      final cCode = c['reward_code']?.toString() ?? '';
      if (cRank == tierRank || cCode == 'TIER_GIFT_$tierRank') {
        return c;
      }
    }
    return null;
  }

  Map<String, dynamic>? getClaimForTierOrProduct(int tierRank, int productId) {
    for (var c in _claimedTierGifts) {
      final orderStatus = (c['orders']?['status'] ?? '').toString().toLowerCase();
      if (orderStatus == 'cancelled') continue;
      final cRank = (c['tier_rank'] as num?)?.toInt();
      final cProd = (c['product_id'] as num?)?.toInt();
      final cCode = c['reward_code']?.toString() ?? '';
      if (cRank == tierRank || cProd == productId || cCode == 'TIER_GIFT_$tierRank') {
        return c;
      }
    }
    return null;
  }

  Future<void> fetchRewards(int userId) async {
    if (userId <= 0) {
      clear();
      return;
    }

    _currentUserId = userId;
    _isLoading = true;
    notifyListeners();

    try {
      final count = await _apiService.getUserPurchasedItemCount(userId);
      final claimed = await _apiService.getClaimedRewards(userId);
      final gifts = await _apiService.getRewardGifts();
      final claimedGifts = await _apiService.getClaimedTierGifts(userId);

      _totalPurchasedItems = count;
      _claimedRewards = Set<String>.from(claimed);
      _rewardGifts = List<Map<String, dynamic>>.from(gifts);
      _claimedTierGifts = claimedGifts;

      _setupRealtimeSubscription(userId);
    } catch (e) {
      debugPrint('Error fetching rewards in RewardsService: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _setupRealtimeSubscription(int userId) {
    if (_subscription == null) {
      try {
        _subscription = Supabase.instance.client
            .channel('public:claimed_rewards:user_$userId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'claimed_rewards',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'user_id',
                value: userId,
              ),
              callback: (payload) {
                debugPrint('Realtime claimed_rewards change: ${payload.eventType}');
                fetchRewards(userId);
              },
            )
            .subscribe();
      } catch (e) {
        debugPrint('Supabase Realtime subscription error: $e');
      }
    }

    if (_ordersSubscription == null) {
      try {
        _ordersSubscription = Supabase.instance.client
            .channel('public:orders:rewards_user_$userId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'orders',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'user_id',
                value: userId,
              ),
              callback: (payload) {
                debugPrint('Realtime orders change for rewards: ${payload.eventType}');
                fetchRewards(userId);
              },
            )
            .subscribe();
      } catch (e) {
        debugPrint('Supabase Realtime orders subscription error: $e');
      }
    }
  }

  Future<Map<String, dynamic>> claimReward(int userId, String rewardCode) async {
    if (userId <= 0) {
      return {'success': false, 'message': 'Invalid user session. Please log in.'};
    }

    if (_claimedRewards.contains(rewardCode)) {
      return {'success': false, 'message': 'Reward already claimed.'};
    }

    if (_isClaiming) {
      return {'success': false, 'message': 'Claim in progress...'};
    }

    _isClaiming = true;
    notifyListeners();

    try {
      final res = await _apiService.claimReward(userId, rewardCode);
      if (res['success'] == true) {
        _claimedRewards.add(rewardCode);
        await fetchRewards(userId);
      }
      return res;
    } catch (e) {
      debugPrint('claimReward error: $e');
      return {'success': false, 'message': 'Failed to claim reward: $e'};
    } finally {
      _isClaiming = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> claimTierGift(
    int userId,
    int tierRank,
    int productId, {
    dynamic addressId,
  }) async {
    if (userId <= 0) {
      return {'success': false, 'code': 'UNAVAILABLE', 'message': 'Invalid user session. Please log in.'};
    }

    if (_isClaiming) {
      return {'success': false, 'code': 'UNAVAILABLE', 'message': 'Claim in progress...'};
    }

    _isClaiming = true;
    notifyListeners();

    try {
      final res = await _apiService.claimTierGift(
        userId,
        tierRank,
        productId,
        addressId: addressId,
      );
      if (res['success'] == true) {
        await fetchRewards(userId);
      }
      return res;
    } catch (e) {
      debugPrint('claimTierGift error: $e');
      return {'success': false, 'code': 'UNAVAILABLE', 'message': 'Failed to claim tier gift: $e'};
    } finally {
      _isClaiming = false;
      notifyListeners();
    }
  }

  void clear() {
    _claimedRewards.clear();
    _rewardGifts.clear();
    _claimedTierGifts.clear();
    _totalPurchasedItems = 0;
    _isLoading = false;
    _isClaiming = false;
    _currentUserId = null;
    if (_subscription != null) {
      try {
        Supabase.instance.client.removeChannel(_subscription!);
      } catch (_) {}
      _subscription = null;
    }
    if (_ordersSubscription != null) {
      try {
        Supabase.instance.client.removeChannel(_ordersSubscription!);
      } catch (_) {}
      _ordersSubscription = null;
    }
    notifyListeners();
  }
}
