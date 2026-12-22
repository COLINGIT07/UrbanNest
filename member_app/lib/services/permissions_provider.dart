import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PermissionsProvider with ChangeNotifier, WidgetsBindingObserver {
  String? _role;
  String? _status;
  Set<String> _permissions = {};
  bool _isLoading = false;
  int? _currentUserId;
  String? _currentUserRole;

  PermissionsProvider() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _currentUserId != null) {
      refreshPermissions();
    }
  }

  String? get role => _role;
  String? get status => _status;
  Set<String> get permissions => _permissions;
  bool get isLoading => _isLoading;

  bool can(String permissionKey) {
    if (_permissions.contains(permissionKey)) return true;
    final r = (_role ?? _currentUserRole ?? '').trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
    if (r == 'admin' || r == 'owner') return true;
    return false;
  }

  Future<void> updateUser(int? userId, String? userRole) async {
    if (userId == null || userId <= 0) {
      clear();
      return;
    }
    _currentUserId = userId;
    _currentUserRole = userRole;
    await fetchPermissions(userId, userRole);
  }

  Future<void> refreshPermissions() async {
    if (_currentUserId != null && _currentUserId! > 0) {
      await fetchPermissions(_currentUserId!, _currentUserRole);
    }
  }

  Future<void> fetchPermissions(int userId, [String? userRole]) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await Supabase.instance.client.rpc(
        'get_my_permissions',
        params: {'p_user_id': userId},
      );

      if (response != null) {
        if (response is Map) {
          _role = response['role']?.toString();
          _status = response['status']?.toString();
          if (response['permissions'] is List) {
            _permissions = List<String>.from(
              (response['permissions'] as List).map((e) => e.toString()),
            ).toSet();
          }
        } else if (response is List && response.isNotEmpty) {
          final first = response.first;
          if (first is Map) {
            _role = first['role']?.toString();
            _status = first['status']?.toString();
            if (first['permissions'] is List) {
              _permissions = List<String>.from(
                (first['permissions'] as List).map((e) => e.toString()),
              ).toSet();
            }
          }
        }
      }

      if (_permissions.isEmpty) {
        _permissions = _getFallbackPermissions(userRole ?? _role);
      }
    } catch (e) {
      debugPrint('Error fetching permissions from RPC get_my_permissions: $e');
      _role = userRole ?? _role;
      _permissions = _getFallbackPermissions(userRole ?? _role);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Set<String> _getFallbackPermissions(String? role) {
    final r = (role ?? '').trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
    if (r == 'admin' || r == 'owner') {
      return {
        'dashboard.view', 'reports.view', 'products.view', 'products.edit',
        'orders.view', 'orders.update', 'orders.cancel', 'orders.refund',
        'messages.view', 'messages.reply', 'members.view', 'members.manage',
        'vouchers.manage', 'banners.manage', 'rewards.manage', 'staff.manage',
      };
    } else if (r == 'manager') {
      return {
        'dashboard.view', 'reports.view', 'products.view',
        'orders.view', 'orders.update', 'orders.cancel', 'orders.refund',
        'messages.view', 'messages.reply', 'members.view',
      };
    } else if (r == 'support_lead') {
      return {
        'products.view', 'orders.view', 'orders.update',
        'messages.view', 'messages.reply', 'members.view',
      };
    } else if (r == 'staff') {
      return {
        'products.view', 'orders.view', 'messages.view',
      };
    }
    return {};
  }

  void clear() {
    _role = null;
    _status = null;
    _permissions.clear();
    _currentUserId = null;
    _currentUserRole = null;
    notifyListeners();
  }
}
