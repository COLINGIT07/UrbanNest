import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/network_error_message.dart';

class WalletService with ChangeNotifier, WidgetsBindingObserver {
  final SupabaseClient _client = Supabase.instance.client;

  double _balance = 0.00;
  bool _isLoading = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _transactions = [];
  final List<RealtimeChannel> _subscriptions = [];
  int? _currentUserId;

  double get balance => _balance;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get transactions => List.unmodifiable(_transactions);

  WalletService() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _currentUserId != null) {
      refreshWallet();
    }
  }

  void setUser(int? userId) {
    if (_currentUserId == userId) return;
    _currentUserId = userId;
    _unsubscribeRealtime();

    if (userId != null && userId > 0) {
      refreshWallet();
      _subscribeRealtime(userId);
    } else {
      _balance = 0.00;
      _transactions = [];
      _errorMessage = null;
      notifyListeners();
    }
  }

  void _subscribeRealtime(int userId) {
    _unsubscribeRealtime();
    try {
      final userCh = _client
          .channel('public:users:wallet_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'users',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id',
              value: userId,
            ),
            callback: (payload) {
              refreshWallet();
            },
          )
          .subscribe();
      _subscriptions.add(userCh);

      final txCh = _client
          .channel('public:wallet_transactions:user_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'wallet_transactions',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              refreshWallet();
            },
          )
          .subscribe();
      _subscriptions.add(txCh);
    } catch (e) {
      debugPrint('Error subscribing to wallet realtime: $e');
    }
  }

  void _unsubscribeRealtime() {
    for (var ch in _subscriptions) {
      _client.removeChannel(ch);
    }
    _subscriptions.clear();
  }

  Future<void> refreshWallet() async {
    if (_currentUserId == null || _currentUserId! <= 0) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Fetch wallet_balance from users
      final userRes = await _client
          .from('users')
          .select('wallet_balance')
          .eq('id', _currentUserId!)
          .maybeSingle();

      if (userRes != null && userRes['wallet_balance'] != null) {
        _balance = (userRes['wallet_balance'] as num).toDouble();
      }

      // 2. Fetch transactions history
      final txRes = await _client
          .from('wallet_transactions')
          .select()
          .eq('user_id', _currentUserId!)
          .order('created_at', ascending: false)
          .limit(30);

      if (txRes is List) {
        _transactions = List<Map<String, dynamic>>.from(txRes);
      }
      debugPrint('Wallet query for user_id: $_currentUserId returned ${_transactions.length} rows.');
    } catch (e) {
      _errorMessage = NetworkErrorMessage.sanitizeEnglish(e);
      debugPrint('Error fetching wallet balance/history for user $_currentUserId: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Calls RPC wallet_apply
  Future<Map<String, dynamic>> walletApply({
    required double amount,
    required String type,
    String? description,
    int? orderId,
    String? reference,
  }) async {
    if (_currentUserId == null || _currentUserId! <= 0) {
      return {'success': false, 'message': 'User not logged in'};
    }

    try {
      debugPrint('wallet_apply RPC call: user=$_currentUserId, amount=$amount, type=$type, ref=$reference');
      final res = await _client.rpc('wallet_apply', params: {
        'p_user_id': _currentUserId,
        'p_amount': amount,
        'p_type': type,
        'p_description': description,
        'p_order_id': orderId,
        'p_reference': reference,
      });

      debugPrint('wallet_apply RPC result: $res');

      if (res is Map) {
        final Map<String, dynamic> result = Map<String, dynamic>.from(res);
        if (result['success'] == true) {
          if (result['balance'] != null) {
            _balance = (result['balance'] as num).toDouble();
          }
          await refreshWallet();
        }
        return result;
      }
      return {'success': false, 'message': 'Invalid response from wallet service'};
    } catch (e) {
      debugPrint('Wallet apply RPC error: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  void clear() {
    _unsubscribeRealtime();
    _currentUserId = null;
    _balance = 0.00;
    _transactions = [];
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unsubscribeRealtime();
    super.dispose();
  }
}
