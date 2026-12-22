import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/theme_service.dart';
import '../services/invoice_pdf_service.dart';
import '../services/permissions_provider.dart';
import '../models/voucher_model.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';
import '../utils/validators.dart';
import 'login_screen.dart';
import 'messages_screen.dart';
import 'order_tracking_screen.dart';

class AccessDeniedScreen extends StatelessWidget {
  final String title;
  const AccessDeniedScreen({super.key, this.title = "You don't have permission"});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.card(context),
        elevation: 0,
        title: Text('Access Denied', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.error.withOpacity(0.15),
                  border: Border.all(color: Theme.of(context).colorScheme.error, width: 2),
                ),
                child: Icon(Icons.lock_outline_rounded, size: 56, color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Your account cannot use this section. Contact the store owner if you need access.',
                style: TextStyle(color: Colors.grey[400], fontSize: 14, height: 1.5),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _requirePermission(BuildContext context, String permission) {
  if (Provider.of<PermissionsProvider>(context, listen: false).can(permission)) {
    return true;
  }
  TopToast.show(
    context,
    "You don't have permission to do this. Contact the store owner.",
    type: ToastType.error,
  );
  return false;
}

class PermissionGuard extends StatelessWidget {
  final String permission;
  final Widget child;

  const PermissionGuard({
    super.key,
    required this.permission,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final permissions = Provider.of<PermissionsProvider>(context);
    if (!permissions.can(permission)) {
      return const AccessDeniedScreen();
    }
    return child;
  }
}

class _AdminTabConfig {
  final String key;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String? permission;
  final Widget Function() builder;

  _AdminTabConfig({
    required this.key,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.permission,
    required this.builder,
  });
}

IconData getCategoryIcon(dynamic cat) {
  if (cat is Map && cat['icon'] != null && cat['icon'].toString().isNotEmpty) {
    final iconKey = cat['icon'].toString();
    if (iconKey == 'chair') return Icons.chair;
    if (iconKey == 'table_restaurant' || iconKey == 'table') return Icons.table_restaurant;
    if (iconKey == 'weekend' || iconKey == 'sofa') return Icons.weekend;
    if (iconKey == 'bed') return Icons.bed;
    if (iconKey == 'wardrobe' || iconKey == 'door_sliding') return Icons.door_sliding;
    if (iconKey == 'cabinet' || iconKey == 'kitchen') return Icons.kitchen;
    if (iconKey == 'desk') return Icons.desk;
    if (iconKey == 'bookshelf' || iconKey == 'menu_book') return Icons.menu_book;
    if (iconKey == 'tv_stand' || iconKey == 'tv') return Icons.tv;
    if (iconKey == 'deck' || iconKey == 'outdoor') return Icons.deck;
    if (iconKey == 'lightbulb_outline' || iconKey == 'lamp') return Icons.lightbulb_outline;
    if (iconKey == 'light') return Icons.light;
    if (iconKey == 'local_florist' || iconKey == 'decor') return Icons.local_florist;
    if (iconKey == 'curtains') return Icons.curtains;
    if (iconKey == 'flatware') return Icons.flatware;
    if (iconKey == 'bathtub') return Icons.bathtub;
    if (iconKey == 'grid_view_rounded' || iconKey == 'category') return Icons.grid_view_rounded;
  }
  final name = cat is Map ? (cat['name'] ?? '').toString() : cat.toString();
  final lower = name.toLowerCase();
  if (lower.contains('wardrobe')) return Icons.door_sliding;
  if (lower.contains('tv') || lower.contains('stand')) return Icons.tv;
  if (lower.contains('cabinet')) return Icons.kitchen;
  if (lower.contains('book') || lower.contains('shelf')) return Icons.menu_book;
  if (lower.contains('sofa') || lower.contains('armchair') || lower.contains('couch') || lower.contains('sectional')) return Icons.weekend;
  if (lower.contains('chair')) return Icons.chair;
  if (lower.contains('table') || lower.contains('dining')) return Icons.table_restaurant;
  if (lower.contains('bed') || lower.contains('storage')) return Icons.bed;
  if (lower.contains('desk') || lower.contains('office')) return Icons.desk;
  if (lower.contains('outdoor') || lower.contains('patio')) return Icons.deck;
  if (lower.contains('lamp') || lower.contains('light')) return Icons.lightbulb_outline;
  if (lower.contains('decor') || lower.contains('flower') || lower.contains('plant')) return Icons.local_florist;
  if (lower.contains('curtain') || lower.contains('drape')) return Icons.curtains;
  if (lower.contains('kitchen') || lower.contains('dining')) return Icons.flatware;
  if (lower.contains('bath')) return Icons.bathtub;
  if (lower.contains('more') || lower.contains('other')) return Icons.grid_view_rounded;
  return Icons.category;
}

class AdminMobileScreen extends StatefulWidget {
  const AdminMobileScreen({super.key});

  @override
  State<AdminMobileScreen> createState() => _AdminMobileScreenState();
}

class _AdminMobileScreenState extends State<AdminMobileScreen> {
  int _currentIndex = 0;
  int? _selectedAdminCategoryId;
  List products = [];
  List orders = [];
  List members = [];
  List conversations = [];
  List categories = [];
  Map<String, dynamic>? stats;
  bool loading = true;
  String? _dashboardDataWarning;
  final _client = Supabase.instance.client;
  RealtimeChannel? _adminMessagesChannel;

  // Order Search & Filter State
  final TextEditingController _orderSearchController = TextEditingController();
  final ScrollController _settingsScrollController = ScrollController();
  String _orderSearchQuery = '';
  String _selectedStatusFilter = 'All';

  List get _filteredOrders {
    return orders.where((o) {
      final status = (o['status'] ?? 'pending').toString().toLowerCase();
      if (_selectedStatusFilter != 'All') {
        if (status != _selectedStatusFilter.toLowerCase()) {
          return false;
        }
      }

      if (_orderSearchQuery.trim().isEmpty) return true;
      final query = _orderSearchQuery.trim().toLowerCase();

      final orderNum = (o['order_number'] ?? '').toString().toLowerCase();
      final orderId = (o['id'] ?? '').toString().toLowerCase();
      final customerName = (o['customer_name'] ?? '').toString().toLowerCase();
      final customerEmail = (o['customer_email'] ?? '').toString().toLowerCase();
      final customerPhone = (o['customer_phone'] ?? '').toString().toLowerCase();
      final amount = (o['total_amount'] ?? '').toString().toLowerCase();

      return orderNum.contains(query) ||
          orderId.contains(query) ||
          customerName.contains(query) ||
          customerEmail.contains(query) ||
          customerPhone.contains(query) ||
          status.contains(query) ||
          amount.contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadAdminConversations();
    _adminMessagesChannel = _client
        .channel('admin-member-messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (_) => _loadAdminConversations(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _orderSearchController.dispose();
    _settingsScrollController.dispose();
    if (_adminMessagesChannel != null) {
      _client.removeChannel(_adminMessagesChannel!);
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      loading = true;
      _dashboardDataWarning = null;
    });
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      try {
        final pRes = await _client.from('products').select('*, categories(name)').neq('status', 'deleted').order('created_at', ascending: false);
        products = (pRes is List && pRes.isNotEmpty) ? pRes : await api.getProducts();
      } catch (_) {
        products = await api.getProducts();
      }

      try {
        var cRes = await _client.from('categories').select().order('name');
        if (cRes is List && cRes.isEmpty) {
          await _client.from('categories').upsert(
            [
              {'name': 'Chairs', 'icon': 'chair'},
              {'name': 'Tables', 'icon': 'table_restaurant'},
              {'name': 'Sofas', 'icon': 'weekend'},
              {'name': 'Beds', 'icon': 'bed'},
              {'name': 'Wardrobes', 'icon': 'wardrobe'},
              {'name': 'Cabinets', 'icon': 'cabinet'},
              {'name': 'Desks', 'icon': 'desk'},
              {'name': 'Bookshelves', 'icon': 'bookshelf'},
              {'name': 'TV Stands', 'icon': 'tv_stand'},
              {'name': 'Outdoor Furniture', 'icon': 'deck'},
            ],
            onConflict: 'name',
            ignoreDuplicates: true,
          );
          cRes = await _client.from('categories').select().order('name');
        }
        categories = cRes is List ? cRes : [];
      } catch (_) {
        // Never use fake local category IDs for product foreign keys.
        categories = [];
      }

      List rawOrders = [];
      List rawMembers = [];
      bool loadedViaRpc = false;
      try {
        final rpcDash = await _client.rpc('get_staff_dashboard_data');
        if (rpcDash is Map && rpcDash['success'] == true) {
          rawOrders = (rpcDash['orders'] as List?) ?? [];
          rawMembers = (rpcDash['members'] as List?) ?? [];
          loadedViaRpc = true;
        }
      } catch (e) {
        debugPrint('Manager dashboard RPC failed: $e');
      }

      if (!loadedViaRpc) {
        final role = (Provider.of<AuthService>(context, listen: false).user?['role'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
        if (role == 'manager' || role == 'admin' || role == 'owner') {
          _dashboardDataWarning = 'Manager reports data is unavailable. Apply the Manager Reports migration in Supabase and confirm this account is active.';
        }
        final oRes = await _client.from('orders').select('*, users(id, name, email, phone, address)').order('created_at', ascending: false);
        rawOrders = oRes is List ? oRes : [];
        final uRes = await _client.from('users').select();
        if (uRes is List) {
          rawMembers = uRes.where((e) {
            final r = (e['role'] ?? '').toString().toLowerCase().trim();
            return r == 'member' || r == '' || !['admin', 'owner', 'manager', 'support_lead', 'staff'].contains(r);
          }).toList();
        }
      }

      orders = List<Map<String, dynamic>>.from(rawOrders.map((e) => Map<String, dynamic>.from(e as Map)));
      for (var o in orders) {
        o['customer_name'] = o['users']?['name'] ?? 'Guest';
        o['customer_email'] = o['users']?['email'] ?? '';
        o['customer_phone'] = o['users']?['phone'] ?? '011-1234 5678';
        o['user_id'] = o['users']?['id'] ?? o['user_id'];

        if (o['voucher_code'] == null || o['voucher_code'].toString().isEmpty) {
          try {
            final trackRes = await _client
                .from('order_tracking')
                .select('description')
                .eq('order_id', o['id'])
                .limit(1);
            if (trackRes is List && trackRes.isNotEmpty) {
              final desc = trackRes[0]['description']?.toString() ?? '';
              if (desc.contains('(Voucher ') && desc.contains(' applied')) {
                final parts = desc.split('(Voucher ');
                if (parts.length > 1) {
                  o['voucher_code'] = parts[1].split(' ').first;
                  if (desc.contains('saved RM ')) {
                    final discPart = desc.split('saved RM ').last.replaceAll(')', '').trim();
                    o['discount_amount'] = double.tryParse(discPart);
                    o['voucher_discount'] = double.tryParse(discPart);
                  }
                }
              }
            }
          } catch (_) {}
        }
      }

      members = List<Map<String, dynamic>>.from(rawMembers.map((e) => Map<String, dynamic>.from(e as Map)));

      double totalSales = 0;
      int validOrdersCount = 0;
      for (var o in orders) {
        final st = (o['status'] ?? '').toString().toLowerCase();
        final pst = (o['payment_status'] ?? '').toString().toLowerCase();
        if (st != 'cancelled' && pst != 'refunded') {
          totalSales += (o['total_amount'] as num?)?.toDouble() ?? 0.0;
          validOrdersCount++;
        }
      }

      stats = {
        'total_orders': validOrdersCount,
        'total_members': members.length,
        'total_products': products.length,
        'sales': totalSales,
      };

      final auth = Provider.of<AuthService>(context, listen: false);
      final adminId = auth.userId;

      try {
        final mRes = await _client.from('messages').select().order('created_at', ascending: false);
        final uResAll = await _client.from('users').select();
        final userMap = {for (var u in (uResAll as List)) u['id']: u};

        Map<int, Map<String, dynamic>> convMap = {};
        for (var m in (mRes as List)) {
          final senderId = (m['sender_id'] as num?)?.toInt() ?? 0;
          final receiverId = (m['receiver_id'] as num?)?.toInt() ?? 0;

          int partnerId = senderId;
          if (senderId == adminId || senderId == 1) {
            partnerId = receiverId;
          }
          if (partnerId == adminId && receiverId != adminId) {
            partnerId = senderId;
          }

          final partnerObj = userMap[partnerId];
          final partnerName = partnerObj?['name'] ?? partnerObj?['email'] ?? 'Member #$partnerId';

          if (!convMap.containsKey(partnerId) && partnerId > 0 && partnerId != adminId) {
            convMap[partnerId] = {
              'user_id': partnerId,
              'name': partnerName,
              'email': partnerObj?['email'] ?? '',
              'last_message': m['message'] ?? '',
              'last_time': m['created_at'],
            };
          }
        }
        conversations = convMap.values.toList();
      } catch (mErr) {
        debugPrint('Admin messages fetch error: $mErr');
      }

    } catch (e) {
      debugPrint('Admin load error: $e');
    } finally {
      setState(() => loading = false);
    }
  }

  Color _getStatusColor(String? status) {
    if (status == null) return Colors.grey;
    final s = status.toLowerCase();
    if (s == 'active' || s == 'delivered' || s == 'confirmed' || s == 'success' || s == 'shipped') {
      return Color(0xFF4CAF50);
    } else if (s == 'pending' || s == 'processing' || s == 'new') {
      return Color(0xFFFFA726);
    } else if (s == 'suspended' || s == 'inactive' || s == 'cancelled' || s == 'rejected' || s == 'expired') {
      return Color(0xFFE53935);
    }
    return AppTheme.borderColor(context);
  }

  Widget _statusPill(String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showProductForm({Map? product}) {
    if (!_requirePermission(context, 'products.edit')) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminProductFormScreen(
          product: product,
          categories: categories,
          onSave: _loadData,
        ),
      ),
    );
  }

  void _deleteProduct(int id) async {
    if (!_requirePermission(context, 'products.edit')) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text('Delete Product', style: TextStyle(color: AppTheme.borderColor(context))),
        content: const Text('Are you sure you want to delete this product?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      products.removeWhere((item) => item['id']?.toString() == id.toString());
    });

    try {
      try {
        await _client.from('cart').delete().eq('product_id', id);
        await _client.from('wishlist').delete().eq('product_id', id);
        await _client.from('product_reviews').delete().eq('product_id', id);
        await _client.from('order_items').update({'product_id': null}).eq('product_id', id);
      } catch (e) {
        debugPrint('Cleanup dependent references error: $e');
      }

      bool success = false;
      try {
        final res = await _client.from('products').delete().eq('id', id).select();
        if (res is List && res.isNotEmpty) success = true;
      } catch (e) {
        debugPrint('Hard delete products error: $e');
      }

      if (!success) {
        try {
          await _client.from('products').update({'status': 'deleted'}).eq('id', id);
        } catch (_) {}
      }

      await _loadData();
      if (mounted) TopToast.show(context, 'Product deleted successfully!', type: ToastType.success);
    } catch (e) {
      await _loadData();
      if (mounted) TopToast.show(context, 'Failed to delete product', type: ToastType.error);
    }
  }

  void _showReportsModal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PermissionGuard(
          permission: 'reports.view',
          child: AdminReportsScreen(stats: stats, orders: orders),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perm = Provider.of<PermissionsProvider>(context);

    final allTabs = [
      _AdminTabConfig(
        key: 'dashboard',
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard,
        permission: 'dashboard.view',
        builder: _buildDashboardTab,
      ),
      _AdminTabConfig(
        key: 'products',
        label: 'Products',
        icon: Icons.inventory_2_outlined,
        activeIcon: Icons.inventory_2,
        permission: 'products.view',
        builder: _buildProductsTab,
      ),
      _AdminTabConfig(
        key: 'orders',
        label: 'Orders',
        icon: Icons.shopping_bag_outlined,
        activeIcon: Icons.shopping_bag,
        permission: 'orders.view',
        builder: _buildOrdersTab,
      ),
      _AdminTabConfig(
        key: 'messages',
        label: 'Messages',
        icon: Icons.chat_outlined,
        activeIcon: Icons.chat,
        permission: 'messages.view',
        builder: _buildMessagesTab,
      ),
      _AdminTabConfig(
        key: 'settings',
        label: 'Settings',
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings,
        permission: null,
        builder: _buildSettingsTab,
      ),
    ];

    final visibleTabs = allTabs;
    final safeIndex = _currentIndex.clamp(0, visibleTabs.length - 1);
    final selectedTab = visibleTabs[safeIndex];
    final selectedTabDenied =
        selectedTab.permission != null && !perm.can(selectedTab.permission!);

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        handleBackPress(context);
      },
      child: Scaffold(
        backgroundColor: AppTheme.bg(context),
        body: selectedTabDenied ? const AccessDeniedScreen() : selectedTab.builder(),
        bottomNavigationBar: visibleTabs.length <= 1
            ? null
            : Container(
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  border: Border(top: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.2))),
                ),
                child: BottomNavigationBar(
                  currentIndex: safeIndex,
                  onTap: (i) => setState(() => _currentIndex = i),
                  backgroundColor: Colors.transparent,
                  selectedItemColor: AppTheme.borderColor(context),
                  unselectedItemColor: Colors.grey,
                  type: BottomNavigationBarType.fixed,
                  items: visibleTabs.map((t) {
                    final showUnread = t.key == 'messages' &&
                        adminConversations.any((conversation) => conversation['has_unread_member_message'] == true);
                    return BottomNavigationBarItem(
                      icon: Stack(clipBehavior: Clip.none, children: [
                        Icon(t.icon),
                        if (showUnread)
                          const Positioned(right: -2, top: -2, child: SizedBox(width: 8, height: 8, child: DecoratedBox(decoration: BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle)))),
                      ]),
                      activeIcon: Stack(clipBehavior: Clip.none, children: [
                        Icon(t.activeIcon),
                        if (showUnread)
                          const Positioned(right: -2, top: -2, child: SizedBox(width: 8, height: 8, child: DecoratedBox(decoration: BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle)))),
                      ]),
                      label: t.label,
                    );
                  }).toList(),
                ),
              ),
      ),
    );
  }

  Widget _buildDashboardTab() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Admin Console', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                    SizedBox(height: 2),
                    Text('UrbanNest Store Control Center', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Reload dashboard data',
                      onPressed: loading ? null : _loadData,
                      icon: loading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold))
                          : Icon(Icons.refresh_rounded, color: AppTheme.borderColor(context)),
                    ),
                    CircleAvatar(
                      backgroundColor: AppTheme.borderColor(context),
                      child: const Icon(Icons.admin_panel_settings, color: Colors.black),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (_dashboardDataWarning != null) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withOpacity(0.5)),
                ),
                child: Text(
                  _dashboardDataWarning!,
                  style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
                ),
              ),
            ],

            Row(
              children: [
                Expanded(child: _statCard('Total Sales', loading ? '…' : 'RM ${((stats?['sales'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(2)}', Icons.attach_money, _showReportsModal)),
                const SizedBox(width: 12),
                Expanded(child: _statCard('Orders', loading ? '…' : '${stats?['total_orders'] ?? 0}', Icons.shopping_bag, () => setState(() => _currentIndex = 2))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _statCard('Products', loading ? '…' : '${stats?['total_products'] ?? 0}', Icons.inventory_2, () => setState(() => _currentIndex = 1))),
                const SizedBox(width: 12),
                Expanded(child: _statCard('Members', loading ? '…' : '${stats?['total_members'] ?? 0}', Icons.people, () => _showMembersModal())),
              ],
            ),
            const SizedBox(height: 28),

            const Text('Recent Orders', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 12),
            ...orders.take(5).map((o) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.15)),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: ListTile(
                    title: Text('#${o['order_number']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text('${o['customer_name']} • RM ${o['total_amount']}', style: TextStyle(color: Colors.grey[400])),
                  trailing: _statusPill(o['status'] ?? 'pending'),
                  onTap: () async {
                    final refreshed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminOrderDetailScreen(
                          order: o,
                          onUpdate: _loadData,
                          onOpenChat: (u) {
                            final int userId = (u['user_id'] as num?)?.toInt() ?? 0;
                            final String userName = u['name'] ?? 'Member';
                            Navigator.push(context, MaterialPageRoute(builder: (_) => AdminChatScreen(userId: userId, userName: userName)));
                          },
                        ),
                      ),
                    );
                    if (refreshed == true && mounted) {
                      setState(() {});
                    }
                  },
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.card(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.borderColor(context), size: 24),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          ],
        ),
      ),
    );
  }

  void _showMembersModal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminMembersScreen(members: members, onUpdate: _loadData),
      ),
    );
  }

  void _showMemberActionDialog(Map member) {
    final status = member['status'] ?? 'active';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text(member['name'] ?? 'Member', style: TextStyle(color: AppTheme.borderColor(context))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${member['email']}', style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            Text('Current Status: $status', style: TextStyle(color: _getStatusColor(status), fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: status == 'active' ? Theme.of(context).colorScheme.error : Color(0xFF4CAF50),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final nextStatus = status == 'active' ? 'suspended' : 'active';
                await _client.from('users').update({'status': nextStatus}).eq('id', member['id']);
                Navigator.pop(ctx);
                _loadData();
                TopToast.show(context, 'Member status updated to $nextStatus', type: ToastType.success);
              },
              child: Text(status == 'active' ? 'Suspend Account' : 'Activate Account'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showCategoryManagementModal() {
    if (!_requirePermission(context, 'products.edit')) return;
    final catNameCtrl = TextEditingController();
    String selectedIconKey = 'lightbulb_outline';

    final List<Map<String, dynamic>> availableIcons = [
      {'name': 'Chairs', 'icon': Icons.chair, 'key': 'chair'},
      {'name': 'Tables', 'icon': Icons.table_restaurant, 'key': 'table_restaurant'},
      {'name': 'Sofas & Armchairs', 'icon': Icons.weekend, 'key': 'weekend'},
      {'name': 'Beds & Storage', 'icon': Icons.bed, 'key': 'bed'},
      {'name': 'Wardrobes', 'icon': Icons.door_sliding, 'key': 'wardrobe'},
      {'name': 'Cabinets', 'icon': Icons.kitchen, 'key': 'cabinet'},
      {'name': 'Desks & Office', 'icon': Icons.desk, 'key': 'desk'},
      {'name': 'Bookshelves', 'icon': Icons.menu_book, 'key': 'bookshelf'},
      {'name': 'TV Stands', 'icon': Icons.tv, 'key': 'tv_stand'},
      {'name': 'Outdoor Furniture', 'icon': Icons.deck, 'key': 'deck'},
      {'name': 'Lamps & Lighting', 'icon': Icons.lightbulb_outline, 'key': 'lightbulb_outline'},
      {'name': 'Pendant / Ceiling Lights', 'icon': Icons.light, 'key': 'light'},
      {'name': 'Home Decor', 'icon': Icons.local_florist, 'key': 'local_florist'},
      {'name': 'Curtains & Drapes', 'icon': Icons.curtains, 'key': 'curtains'},
      {'name': 'Kitchenware', 'icon': Icons.flatware, 'key': 'flatware'},
      {'name': 'Bathroom', 'icon': Icons.bathtub, 'key': 'bathtub'},
      {'name': 'General / Other', 'icon': Icons.category, 'key': 'category'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Manage Categories & Icons',
                          style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 17),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey, size: 20),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Add New Category:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: catNameCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Category Name',
                        labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                        filled: true,
                        fillColor: Colors.black38,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Select Category Icon:', style: TextStyle(color: Colors.white, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedIconKey,
                      dropdownColor: AppTheme.card(context),
                      borderRadius: BorderRadius.circular(12),
                      icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.borderColor(context)),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.black38,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: availableIcons.map((ic) {
                        return DropdownMenuItem<String>(
                          value: ic['key'],
                          child: Row(
                            children: [
                              Icon(ic['icon'], color: AppTheme.borderColor(context), size: 20),
                              const SizedBox(width: 10),
                              Text(ic['name'], style: const TextStyle(color: Colors.white, fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedIconKey = val);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.borderColor(context), foregroundColor: AppTheme.onAccent(context)),
                        onPressed: () async {
                          final name = catNameCtrl.text.trim();
                          if (name.isEmpty) {
                            TopToast.show(modalCtx, 'Please enter a category name', type: ToastType.warning);
                            return;
                          }
                          try {
                            final existingCategory = await _client
                                .from('categories')
                                .select('id, name')
                                .ilike('name', name)
                                .maybeSingle();
                            if (existingCategory != null) {
                              TopToast.show(modalCtx, 'Category "$name" already exists.', type: ToastType.warning);
                              return;
                            }

                            try {
                              await _client.from('categories').insert({
                                'name': name,
                                'icon': selectedIconKey,
                              });
                            } catch (insertErr) {
                              final errStr = insertErr.toString().toLowerCase();
                              if (errStr.contains('column') && errStr.contains('icon')) {
                                await _client.from('categories').insert({'name': name});
                              } else {
                                rethrow;
                              }
                            }

                            catNameCtrl.clear();
                            final cRes = await _client.from('categories').select().order('name');
                            setDialogState(() {
                              categories = cRes;
                            });
                            setState(() {});
                            _loadData();
                            Navigator.pop(modalCtx);
                            if (mounted) {
                              TopToast.show(context, 'Category "$name" added successfully!', type: ToastType.success);
                            }
                          } catch (e) {
                            final errStr = e.toString().toLowerCase();
                            String userMsg = 'Failed to add category. Please try again.';
                            if (errStr.contains('duplicate') || errStr.contains('unique') || errStr.contains('already exists')) {
                              userMsg = 'Category "$name" already exists. Please use a different name.';
                            }
                            if (mounted) TopToast.show(modalCtx, userMsg, type: ToastType.error);
                          }
                        },
                        child: const Text('Add Category', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Existing Categories:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: categories.length,
                        itemBuilder: (_, i) {
                          final cat = categories[i];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              getCategoryIcon(cat),
                              color: AppTheme.borderColor(context),
                              size: 20,
                            ),
                            title: Text(cat['name'] ?? '', style: const TextStyle(color: Colors.white)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.edit, color: AppTheme.borderColor(context), size: 18),
                                  tooltip: 'Edit Category',
                                  onPressed: () => _showEditCategoryDialog(cat, setDialogState),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error, size: 18),
                                  tooltip: 'Remove Category',
                                  onPressed: () async {
                                    try {
                                      await _client.from('categories').delete().eq('id', cat['id']);
                                      final cRes = await _client.from('categories').select().order('name');
                                      setDialogState(() {
                                        categories = cRes;
                                      });
                                      setState(() {});
                                      _loadData();
                                      if (mounted) TopToast.show(modalCtx, 'Category deleted', type: ToastType.info);
                                    } catch (e) {
                                      if (mounted) TopToast.show(modalCtx, 'Cannot delete category in use by products', type: ToastType.error);
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showEditCategoryDialog(Map cat, Function setParentState) {
    final editNameCtrl = TextEditingController(text: cat['name'] ?? '');
    String editIconKey = cat['icon']?.toString() ?? 'category';

    final List<Map<String, dynamic>> availableIcons = [
      {'name': 'Chairs', 'icon': Icons.chair, 'key': 'chair'},
      {'name': 'Tables', 'icon': Icons.table_restaurant, 'key': 'table_restaurant'},
      {'name': 'Sofas & Armchairs', 'icon': Icons.weekend, 'key': 'weekend'},
      {'name': 'Beds & Storage', 'icon': Icons.bed, 'key': 'bed'},
      {'name': 'Wardrobes', 'icon': Icons.door_sliding, 'key': 'wardrobe'},
      {'name': 'Cabinets', 'icon': Icons.kitchen, 'key': 'cabinet'},
      {'name': 'Desks & Office', 'icon': Icons.desk, 'key': 'desk'},
      {'name': 'Bookshelves', 'icon': Icons.menu_book, 'key': 'bookshelf'},
      {'name': 'TV Stands', 'icon': Icons.tv, 'key': 'tv_stand'},
      {'name': 'Outdoor Furniture', 'icon': Icons.deck, 'key': 'deck'},
      {'name': 'Lamps & Lighting', 'icon': Icons.lightbulb_outline, 'key': 'lightbulb_outline'},
      {'name': 'Pendant / Ceiling Lights', 'icon': Icons.light, 'key': 'light'},
      {'name': 'Home Decor', 'icon': Icons.local_florist, 'key': 'local_florist'},
      {'name': 'Curtains & Drapes', 'icon': Icons.curtains, 'key': 'curtains'},
      {'name': 'Kitchenware', 'icon': Icons.flatware, 'key': 'flatware'},
      {'name': 'Bathroom', 'icon': Icons.bathtub, 'key': 'bathtub'},
      {'name': 'General / Other', 'icon': Icons.category, 'key': 'category'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setEditState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rename / Edit "${cat['name'] ?? 'Category'}"',
                          style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey, size: 20),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: editNameCtrl,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: 'Category Name',
                        labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                        filled: true,
                        fillColor: Colors.black38,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Category Icon:', style: TextStyle(color: Colors.white, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: availableIcons.any((ic) => ic['key'] == editIconKey) ? editIconKey : 'category',
                      dropdownColor: AppTheme.card(context),
                      borderRadius: BorderRadius.circular(12),
                      icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.borderColor(context)),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.black38,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: availableIcons.map((ic) {
                        return DropdownMenuItem<String>(
                          value: ic['key'],
                          child: Row(
                            children: [
                              Icon(ic['icon'], color: AppTheme.borderColor(context), size: 20),
                              const SizedBox(width: 10),
                              Text(ic['name'], style: const TextStyle(color: Colors.white, fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setEditState(() => editIconKey = val);
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.borderColor(context),
                          foregroundColor: AppTheme.onAccent(context),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final newName = editNameCtrl.text.trim();
                          if (newName.isEmpty) return;
                          try {
                            try {
                              await _client.from('categories').update({
                                'name': newName,
                                'icon': editIconKey,
                              }).eq('id', cat['id']);
                            } catch (_) {
                              await _client.from('categories').update({
                                'name': newName,
                              }).eq('id', cat['id']);
                            }

                            cat['name'] = newName;
                            cat['icon'] = editIconKey;

                            final cRes = await _client.from('categories').select().order('name');
                            setParentState(() {
                              categories = cRes;
                            });
                            setState(() {});
                            _loadData();
                            if (!mounted) return;
                            Navigator.pop(ctx);
                            TopToast.show(context, 'Category updated successfully!', type: ToastType.success);
                          } catch (e) {
                            final errStr = e.toString().toLowerCase();
                            String userMsg = 'Failed to update category. Please try again.';
                            if (errStr.contains('duplicate') || errStr.contains('unique') || errStr.contains('already exists')) {
                              userMsg = 'Category name already exists.';
                            }
                            TopToast.show(context, userMsg, type: ToastType.error);
                          }
                        },
                        child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  IconData _getCategoryIcon(dynamic cat) {
    return getCategoryIcon(cat);
  }

  int _countProductsForCat(dynamic cat) {
    if (cat is! Map) return 0;
    final int catId = (cat['id'] as num?)?.toInt() ?? int.tryParse(cat['id']?.toString() ?? '') ?? 0;

    return products.where((p) {
      final pCatId = (p['category_id'] as num?)?.toInt() ?? int.tryParse(p['category_id']?.toString() ?? '');
      return pCatId == catId;
    }).length;
  }

  Widget _buildProductsTab() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Products Overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.borderColor(context),
                          side: BorderSide(color: AppTheme.borderColor(context)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          minimumSize: Size.zero,
                        ),
                        onPressed: _showCategoryManagementModal,
                        icon: const Icon(Icons.category, size: 14),
                        label: const Text('Categories', style: TextStyle(fontSize: 11)),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.borderColor(context),
                          foregroundColor: AppTheme.onAccent(context),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          minimumSize: Size.zero,
                        ),
                        onPressed: () => _showProductForm(),
                        icon: const Icon(Icons.add, size: 14),
                        label: const Text('Add', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Square Category Tiles Grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 1.05,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: categories.length + 2,
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminCategoryProductsScreen(
                              category: {'id': 0, 'name': 'All Products', 'icon': 'grid_view_rounded'},
                              categories: categories,
                              onUpdate: _loadData,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.card(context),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.borderColor(context).withOpacity(0.4),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.grid_view_rounded,
                              color: AppTheme.borderColor(context),
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'All Products',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${products.length} items',
                              style: const TextStyle(color: Colors.grey, fontSize: 9),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (i == 1) {
                    final giftCount = products.where((p) => p['is_reward_gift'] == true).length;
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminCategoryProductsScreen(
                              category: {'id': 'gifts', 'name': 'Reward Gifts', 'icon': 'card_giftcard'},
                              categories: categories,
                              onUpdate: _loadData,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.card(context),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.borderColor(context).withOpacity(0.4),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.card_giftcard,
                              color: AppTheme.borderColor(context),
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Reward Gifts',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$giftCount items',
                              style: const TextStyle(color: Colors.grey, fontSize: 9),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final cat = categories[i - 2];
                  final String catName = cat['name'] ?? 'Category';
                  final int count = _countProductsForCat(cat);

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdminCategoryProductsScreen(
                            category: cat,
                            categories: categories,
                            onUpdate: _loadData,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.card(context),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppTheme.borderColor(context).withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _getCategoryIcon(cat),
                            color: AppTheme.borderColor(context),
                            size: 26,
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              catName,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$count items',
                            style: const TextStyle(color: Colors.grey, fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersTab() {
    final filtered = _filteredOrders;
    final statusList = ['All', 'Pending', 'Processing', 'Shipped', 'Confirmed', 'Delivered', 'Cancelled'];

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header title and count badge
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Order Management',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor(context).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  child: Text(
                    '${filtered.length}/${orders.length} Orders',
                    style: TextStyle(
                      color: AppTheme.borderColor(context),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Order Search Input Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _orderSearchController,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              onChanged: (val) {
                setState(() {
                  _orderSearchQuery = val;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by Order ID',
                hintStyle: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 13,
                  fontWeight: FontWeight.normal,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppTheme.borderColor(context),
                  size: 22,
                ),
                suffixIcon: _orderSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: Colors.grey, size: 18),
                        onPressed: () {
                          _orderSearchController.clear();
                          setState(() {
                            _orderSearchQuery = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.card(context),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppTheme.borderColor(context).withOpacity(0.2),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppTheme.borderColor(context),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),

          // Horizontal Status Filter Chips Bar
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: statusList.map((st) {
                final isSelected = _selectedStatusFilter == st;
                final count = st == 'All'
                    ? orders.length
                    : orders.where((o) => (o['status'] ?? 'pending').toString().toLowerCase() == st.toLowerCase()).length;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedStatusFilter = st;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.borderColor(context)
                          : AppTheme.card(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.borderColor(context)
                            : Colors.white24,
                      ),
                    ),
                    child: Text(
                      '$st ($count)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected
                            ? Colors.black
                            : Colors.grey[300],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Orders List or Empty Search Results
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                : filtered.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 64,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No matching orders found',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _orderSearchQuery.isNotEmpty
                                    ? 'No orders match "${_orderSearchQuery}" in ${_selectedStatusFilter} status.'
                                    : 'No orders with status "${_selectedStatusFilter}".',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.borderColor(context),
                                  foregroundColor: AppTheme.onAccent(context),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Reset Search & Filters', style: TextStyle(fontWeight: FontWeight.bold)),
                                onPressed: () {
                                  _orderSearchController.clear();
                                  setState(() {
                                    _orderSearchQuery = '';
                                    _selectedStatusFilter = 'All';
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final o = filtered[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppTheme.card(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.borderColor(context).withOpacity(0.15),
                              ),
                            ),
                            child: ListTile(
                              title: Text(
                                '#${o['order_number']}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${o['customer_name']} • RM ${o['total_amount']}',
                                style: TextStyle(
                                  color: Colors.grey[300],
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: _statusPill(o['status'] ?? 'pending'),
                              onTap: () async {
                                final refreshed = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AdminOrderDetailScreen(
                                      order: o,
                                      onUpdate: _loadData,
                                      onOpenChat: (u) {
                                        setState(() => _currentIndex = 3);
                                      },
                                    ),
                                  ),
                                );
                                if (refreshed == true && mounted) {
                                  setState(() {});
                                }
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  List adminConversations = [];
  bool loadingAdminConversations = true;
  final TextEditingController _adminSearchCtrl = TextEditingController();
  String _adminSearchQuery = '';

  Future<void> _loadAdminConversations() async {
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final list = await api.getAdminConversations();
      if (mounted) {
        setState(() {
          adminConversations = list;
          loadingAdminConversations = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loadingAdminConversations = false);
    }
  }

  Widget _buildMessagesTab() {
    final filtered = adminConversations.where((c) {
      final name = (c['name'] ?? '').toString().toLowerCase();
      final email = (c['email'] ?? '').toString().toLowerCase();
      return name.contains(_adminSearchQuery.toLowerCase()) || email.contains(_adminSearchQuery.toLowerCase());
    }).toList();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Member Inquiries & Chat', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
                IconButton(
                  tooltip: 'Refresh messages',
                  onPressed: _loadAdminConversations,
                  icon: Icon(Icons.refresh_rounded, color: AppTheme.borderColor(context)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _adminSearchCtrl,
              onChanged: (val) => setState(() => _adminSearchQuery = val),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search member name or email',
                hintStyle: TextStyle(color: Colors.grey[500]),
                prefixIcon: Icon(Icons.search, color: AppTheme.borderColor(context)),
                filled: true,
                fillColor: AppTheme.card(context),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: loadingAdminConversations
                ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                : filtered.isEmpty
                    ? Center(child: Text('No active chats', style: TextStyle(color: Colors.grey[400])))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final c = filtered[i];
                          final name = c['name'] ?? 'Member';
                          final email = c['email'] ?? '';
                          final lastMsg = c['last_message'] ?? '';
                          final isUnread = c['has_unread_member_message'] == true;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.card(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: isUnread ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.15)),
                            ),
                            child: ListTile(
                              leading: Stack(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppTheme.borderColor(context),
                                    child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: TextStyle(color: AppTheme.onAccent(context), fontWeight: FontWeight.bold)),
                                  ),
                                    if (isUnread)
                                      const Positioned(
                                        right: 0,
                                        top: 0,
                                        child: SizedBox(width: 10, height: 10, child: DecoratedBox(decoration: BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle))),
                                      ),
                                ],
                              ),
                              title: Text(name, style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (email.isNotEmpty) Text(email, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                                  const SizedBox(height: 2),
                                  Text(lastMsg, style: TextStyle(color: isUnread ? AppTheme.text(context) : AppTheme.subtext(context), fontSize: 13, fontWeight: isUnread ? FontWeight.bold : FontWeight.normal), maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                              trailing: Icon(Icons.chevron_right, color: AppTheme.borderColor(context)),
                              onTap: () {
                                _openAdminChatWithUser(c['thread_user_id'], name);
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    final auth = Provider.of<AuthService>(context);
    final perm = Provider.of<PermissionsProvider>(context);

    return SafeArea(
      child: ListView(
        controller: _settingsScrollController,
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Admin Settings', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),

          Container(
              decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: Icon(Icons.bar_chart_outlined, color: AppTheme.borderColor(context)),
                title: const Text('Reports & Analytics', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('View store revenue, sales breakdown & stats', style: TextStyle(color: Colors.grey, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PermissionGuard(
                        permission: 'reports.view',
                        child: AdminReportsScreen(stats: stats, orders: orders),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

          Container(
              decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: Icon(Icons.people_outline, color: AppTheme.borderColor(context)),
                title: const Text('Registered Members', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('View and manage member accounts', style: TextStyle(color: Colors.grey, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PermissionGuard(
                        permission: 'members.view',
                        child: AdminMembersScreen(members: members, onUpdate: _loadData),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

          Container(
              decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: Icon(Icons.badge_outlined, color: AppTheme.borderColor(context)),
                title: const Text('Staff & Roles Management', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Manage store staff members & permissions', style: TextStyle(color: Colors.grey, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PermissionGuard(
                        permission: 'staff.manage',
                        child: AdminStaffScreen(),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

          Container(
              decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: Icon(Icons.confirmation_number_outlined, color: AppTheme.borderColor(context)),
                title: const Text('Manage Vouchers & Promos', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Create discount vouchers & promo codes', style: TextStyle(color: Colors.grey, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PermissionGuard(
                        permission: 'vouchers.manage',
                        child: AdminVoucherScreen(),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

          Container(
              decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: Icon(Icons.add_a_photo_outlined, color: AppTheme.borderColor(context)),
                title: const Text('Manage Home Banner & Photo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Upload hero photo, edit title & subtitle', style: TextStyle(color: Colors.grey, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PermissionGuard(
                        permission: 'banners.manage',
                        child: AdminBannerScreen(),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

          Container(
              decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: Icon(Icons.card_giftcard_outlined, color: AppTheme.borderColor(context)),
                title: const Text('Rewards & Gifts Management', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Configure claimable reward gifts & tiers', style: TextStyle(color: Colors.grey, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PermissionGuard(
                        permission: 'rewards.manage',
                        child: AdminCategoryProductsScreen(
                          category: const {'id': 'gifts', 'name': 'Reward Gifts', 'icon': 'card_giftcard'},
                          categories: categories,
                          onUpdate: _loadData,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error, foregroundColor: Colors.white, padding: EdgeInsets.symmetric(vertical: 16)),
              onPressed: () async {
                await AuthService.confirmAndLogout(context);
              },
              child: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _openAdminChatWithUser(int userId, String userName) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminChatScreen(userId: userId, userName: userName),
      ),
    );
    _loadAdminConversations();
  }


}

// Full-Page Admin Product Add/Edit Screen (Spacious & Clean)
class AdminProductFormScreen extends StatefulWidget {
  final Map? product;
  final List categories;
  final VoidCallback onSave;

  const AdminProductFormScreen({
    super.key,
    this.product,
    required this.categories,
    required this.onSave,
  });

  @override
  State<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends State<AdminProductFormScreen> {
  final _productFormKey = GlobalKey<FormState>();
  final ScrollController _productScrollCtrl = ScrollController();

  late final bool isEdit;
  late final TextEditingController nameCtrl;
  late final TextEditingController priceCtrl;
  late final TextEditingController stockCtrl;
  late final TextEditingController descCtrl;
  late final TextEditingController widthCtrl;
  late final TextEditingController heightCtrl;
  late final TextEditingController depthCtrl;
  late final TextEditingController weightCtrl;
  late final TextEditingController model3dCtrl;
  late final TextEditingController mainImageCtrl;
  late final TextEditingController mainColorNameCtrl;
  late String imageUrl;
  String? mainColorImageUrl;
  late int selectedCat;
  late bool is360Enabled;
  List<Map<String, dynamic>> colorVariants = [];
  bool uploading = false;
  bool uploadingColorImage = false;
  bool uploadingModel = false;
  bool saving = false;
  bool _showValidationErrors = false;
  bool isRewardGift = false;
  int? giftTierRank;

  @override
  void dispose() {
    _productScrollCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    isEdit = p != null && p['id'] != null;
    isRewardGift = p?['is_reward_gift'] == true;
    final rawGiftTierRank = p?['gift_tier_rank'];
    giftTierRank = rawGiftTierRank is num
        ? rawGiftTierRank.toInt()
        : int.tryParse(rawGiftTierRank?.toString() ?? '');
    nameCtrl = TextEditingController(text: p?['name'] ?? '');
    priceCtrl = TextEditingController(text: p?['price']?.toString() ?? '');
    stockCtrl = TextEditingController(text: p?['stock']?.toString() ?? '10');
    descCtrl = TextEditingController(text: p?['description'] ?? '');

    final initialDims = p?['dimensions'] is Map ? p!['dimensions'] : {};
    widthCtrl = TextEditingController(text: initialDims['width']?.toString() ?? '78');
    heightCtrl = TextEditingController(text: initialDims['height']?.toString() ?? '82');
    depthCtrl = TextEditingController(text: initialDims['depth']?.toString() ?? '75');
    weightCtrl = TextEditingController(text: initialDims['weight']?.toString() ?? '12.5 kg');

    final rawModel = p?['model_3d'] ?? p?['ar_model'];
    final initialModel = (p == null || rawModel == null || rawModel.toString().trim().isEmpty)
        ? ''
        : resolveModelUrl(rawModel.toString(), productName: p?['name']?.toString());
    model3dCtrl = TextEditingController(text: initialModel);
    imageUrl = p?['image'] ?? '';
    mainColorImageUrl = p?['color_image'] ?? p?['main_color_image'];
    mainImageCtrl = TextEditingController(text: imageUrl);
    mainColorNameCtrl = TextEditingController(text: p?['color_name'] ?? p?['main_color_name'] ?? 'Standard Color');

    final raw360 = p?['is_360_enabled'];
    if (raw360 == false || raw360 == 0 || raw360 == '0' || raw360 == 'false') {
      is360Enabled = false;
    } else {
      is360Enabled = true;
    }

    final activeCats = widget.categories;

    final rawCategoryId = p?['category_id'];
    final parsedCategoryId = (rawCategoryId is num ? rawCategoryId.toInt() : null) ??
        int.tryParse(rawCategoryId?.toString() ?? '');
    selectedCat = widget.categories.isNotEmpty
        ? (widget.categories.any((c) => int.tryParse(c['id'].toString()) == parsedCategoryId)
            ? parsedCategoryId!
            : int.parse(widget.categories.first['id'].toString()))
        : (parsedCategoryId ?? 0);

    if (p?['colors'] != null && p!['colors'] is List) {
      final List rawList = p!['colors'];
      if (rawList.isNotEmpty) {
        final mainItem = rawList[0] is Map ? rawList[0] : {};
        mainColorNameCtrl.text = (mainItem['name'] ?? p?['color_name'] ?? 'Standard Color').toString();
        if (mainItem['image'] != null && mainItem['image'].toString().isNotEmpty) {
          imageUrl = mainItem['image'].toString();
        }
        if (mainItem['color_image'] != null && mainItem['color_image'].toString().isNotEmpty) {
          mainColorImageUrl = mainItem['color_image'].toString();
        }

        for (int i = 1; i < rawList.length; i++) {
          final c = rawList[i];
          if (c is Map) {
            final cName = c['name'] ?? '';
            final cImage = c['image'] ?? imageUrl;
            final cColorImg = c['color_image'] ?? c['swatch_image'];
            final cGlb = c['glb_url'] ?? '';
            final cGlbText = (cGlb.toString().isNotEmpty && cGlb.toString() != initialModel) ? cGlb.toString() : '';

            colorVariants.add({
              'name': cName,
              'image': cImage,
              'color_image': cColorImg,
              'glb_url': cGlbText,
              'nameController': TextEditingController(text: cName.toString()),
              'imageController': TextEditingController(text: cImage.toString()),
              'colorImageController': TextEditingController(text: cColorImg?.toString() ?? ''),
              'glbController': TextEditingController(text: cGlbText),
            });
          }
        }
      }
    }
  }

  InputDecoration _adminInputDeco(String label, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14),
      hintStyle: TextStyle(color: Colors.grey[400]),
      filled: true,
      fillColor: AppTheme.card(context),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.2))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _modernGoldUploadButton({required String label, required VoidCallback onPressed, bool isUploading = false}) {
    return InkWell(
      onTap: isUploading ? null : onPressed,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.borderColor(context).withOpacity(0.25),
              AppTheme.card(context),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppTheme.borderColor(context).withOpacity(0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            isUploading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.borderColor(context)),
                  )
                : Icon(Icons.cloud_upload_rounded, color: AppTheme.borderColor(context), size: 22),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                isUploading ? 'Uploading...' : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.borderColor(context),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadGlb(TextEditingController controller, {Map<String, dynamic>? variant}) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['glb'],
      allowMultiple: false,
    );
    if (files.isEmpty) return;

    final picked = files.single;
    if (!picked.name.toLowerCase().endsWith('.glb')) {
      TopToast.show(context, 'Choose a .glb model file', type: ToastType.warning);
      return;
    }
    final fileSize = picked.lengthSync() ?? await picked.length();
    if (fileSize > 100 * 1024 * 1024) {
      TopToast.show(context, 'GLB files must be 100 MB or smaller', type: ToastType.warning);
      return;
    }
    final path = picked.path;
    if (path == null) {
      TopToast.show(context, 'Could not access the selected file', type: ToastType.error);
      return;
    }

    setState(() {
      if (variant == null) {
        uploadingModel = true;
      } else {
        variant['uploadingGlb'] = true;
      }
    });
    try {
      final safeName = picked.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final fileName = 'models/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      await Supabase.instance.client.storage.from('products').upload(
        fileName,
        File(path),
        fileOptions: const FileOptions(contentType: 'model/gltf-binary'),
      );
      final url = Supabase.instance.client.storage.from('products').getPublicUrl(fileName);
      setState(() {
        controller.text = url;
        if (variant != null) variant['glb_url'] = url;
      });
      TopToast.show(context, '3D model uploaded successfully', type: ToastType.success);
    } catch (e) {
      TopToast.show(context, 'GLB upload failed: $e', type: ToastType.error);
    } finally {
      if (mounted) {
        setState(() {
          if (variant == null) {
            uploadingModel = false;
          } else {
            variant['uploadingGlb'] = false;
          }
        });
      }
    }
  }

  Widget _buildTierChip(int tierVal, String tierLabel, String tierName, IconData icon, int? selectedTier, Function(int) onSelected) {
    final isSelected = selectedTier == tierVal;
    return Expanded(
      child: InkWell(
        onTap: () => onSelected(tierVal),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [AppTheme.borderColor(context).withOpacity(0.35), AppTheme.borderColor(context).withOpacity(0.15)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected ? null : AppTheme.bg(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.25),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [BoxShadow(color: AppTheme.borderColor(context).withOpacity(0.3), blurRadius: 8, spreadRadius: 1)]
                : [],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isSelected ? AppTheme.borderColor(context) : Colors.grey[400], size: 20),
              const SizedBox(height: 3),
              Text(
                tierLabel,
                style: TextStyle(
                  color: isSelected ? AppTheme.borderColor(context) : Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                tierName,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[400],
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProduct() async {
    if (!_requirePermission(context, 'products.edit')) return;
    if (saving) return;
    setState(() => _showValidationErrors = true);
    if (!_productFormKey.currentState!.validate()) {
      _productScrollCtrl.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      TopToast.show(context, 'Please fill in the required fields.', type: ToastType.warning);
      return;
    }

    setState(() => saving = true);
    final _client = Supabase.instance.client;

    final mainColorName = mainColorNameCtrl.text.trim().isNotEmpty
        ? mainColorNameCtrl.text.trim()
        : 'Standard Color';

    final cleanMainGlb = model3dCtrl.text
        .replaceAll('\n', '')
        .replaceAll('\r', '')
        .replaceAll(' ', '')
        .trim();

    final mainColorObj = {
      'name': mainColorName,
      'image': imageUrl,
      'color_image': mainColorImageUrl ?? '',
      'glb_url': cleanMainGlb,
    };

    final formattedColors = <Map<String, dynamic>>[];
    formattedColors.add(mainColorObj);

    for (var v in colorVariants) {
      final vName = v['nameController']?.text.trim().isNotEmpty == true
          ? v['nameController']!.text.trim()
          : (v['name'] ?? 'Color');
      final vImg = v['imageController']?.text.trim().isNotEmpty == true
          ? v['imageController']!.text.trim()
          : (v['image'] ?? imageUrl);
      final vColorImg = v['colorImageController']?.text.trim().isNotEmpty == true
          ? v['colorImageController']!.text.trim()
          : (v['color_image'] ?? mainColorImageUrl ?? '');
      final vGlbRaw = v['glbController']?.text.trim().isNotEmpty == true
          ? v['glbController']!.text.trim()
          : cleanMainGlb;
      final vGlb = vGlbRaw.replaceAll('\n', '').replaceAll('\r', '').replaceAll(' ', '');

      formattedColors.add({
        'name': vName,
        'image': vImg,
        'color_image': vColorImg,
        'glb_url': vGlb,
      });
    }

    final String name = nameCtrl.text.trim();
    if (name.isEmpty) {
      TopToast.show(context, 'Please enter product name', type: ToastType.warning);
      return;
    }

    final priceVal = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
    if (!isRewardGift && priceVal <= 0) {
      TopToast.show(context, 'Price must be greater than RM 0.00 for normal products', type: ToastType.warning);
      return;
    }
    if (isRewardGift && priceVal <= 0) {
      TopToast.show(context, 'Please enter real value (RM) greater than 0', type: ToastType.warning);
      return;
    }

    if (isRewardGift && giftTierRank == null) {
      TopToast.show(context, 'Please select unlocked tier for reward gift', type: ToastType.warning);
      return;
    }

    int? categoryIdForSave;
    if (!isRewardGift) {
      try {
        final dbCategories = await _client.from('categories').select('id, name');
        final rows = List<Map<String, dynamic>>.from(dbCategories);
        Map<String, dynamic>? matched = rows.cast<Map<String, dynamic>?>().firstWhere(
          (row) => int.tryParse(row?['id']?.toString() ?? '') == selectedCat,
          orElse: () => null,
        );

        if (matched == null && widget.categories.isNotEmpty) {
          final uiCategory = widget.categories.firstWhere(
            (row) => int.tryParse(row['id']?.toString() ?? '') == selectedCat,
            orElse: () => <String, dynamic>{},
          );
          final categoryName = (uiCategory['name'] ?? '').toString().trim().toLowerCase();
          if (categoryName.isNotEmpty) {
            for (final row in rows) {
              if ((row['name'] ?? '').toString().trim().toLowerCase() == categoryName) {
                matched = row;
                break;
              }
            }
          }
        }

        if (matched == null && widget.categories.isEmpty && rows.isNotEmpty) {
          matched = rows.first;
        }

        categoryIdForSave = int.tryParse(matched?['id']?.toString() ?? '');
        if (categoryIdForSave == null) {
          TopToast.show(context, 'This category is missing in Supabase. Add it in Categories, then retry.', type: ToastType.error);
          setState(() => saving = false);
          return;
        }
      } catch (e) {
        TopToast.show(context, 'Could not verify the category: $e', type: ToastType.error);
        setState(() => saving = false);
        return;
      }
    }

    final body = {
      'name': name,
      'category_id': isRewardGift ? null : categoryIdForSave,
      'price': priceVal,
      'stock': int.tryParse(stockCtrl.text) ?? 10,
      'image': imageUrl,
      'color_name': mainColorName,
      'color_image': mainColorImageUrl ?? '',
      'colors': formattedColors,
      'description': descCtrl.text.trim(),
      'dimensions': {
        'width': widthCtrl.text.trim(),
        'height': heightCtrl.text.trim(),
        'depth': depthCtrl.text.trim(),
        'weight': weightCtrl.text.trim(),
      },
      'model_3d': cleanMainGlb,
      'ar_model': cleanMainGlb,
      'is_360_enabled': is360Enabled,
      'is_featured': true,
      'status': 'active',
      'is_reward_gift': isRewardGift,
      'gift_tier_rank': isRewardGift ? giftTierRank : null,
    };

    try {
      try {
        if (isEdit && widget.product?['id'] != null) {
          await _client.from('products').update(body).eq('id', widget.product!['id']);
        } else {
          await _client.from('products').insert(body);
        }
      } catch (dbError) {
        if (dbError.toString().contains('is_360_enabled') || dbError.toString().contains('color_image') || dbError.toString().contains('color_name')) {
          final fallbackBody = Map<String, dynamic>.from(body)
            ..remove('is_360_enabled')
            ..remove('color_image')
            ..remove('color_name');
          if (!is360Enabled) {
            fallbackBody['model_3d'] = '';
            fallbackBody['ar_model'] = '';
          }
          if (isEdit && widget.product?['id'] != null) {
            await _client.from('products').update(fallbackBody).eq('id', widget.product!['id']);
          } else {
            await _client.from('products').insert(fallbackBody);
          }
        } else {
          rethrow;
        }
      }
      widget.onSave();
      if (!mounted) return;
      Navigator.pop(context);
      TopToast.show(context, 'Product saved successfully!', type: ToastType.success);
    } catch (e) {
      if (!mounted) return;
      final errStr = e.toString();
      if (errStr.contains('products_category_id_fkey')) {
        TopToast.show(context, 'Category changed. Refresh the Categories list and try again.', type: ToastType.error);
      } else if (errStr.contains('products_price_rule') || errStr.contains('price')) {
        TopToast.show(context, 'Normal products must cost more than RM 0.00. Turn on Reward gift for free items.', type: ToastType.error);
      } else {
        TopToast.show(context, 'Save failed: $e', type: ToastType.error);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCats = widget.categories;

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(isEdit ? 'Edit Product' : 'Add Product', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _productScrollCtrl,
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _productFormKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  validator: AppValidators.validateProductName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  decoration: _adminInputDeco('Product Name *'),
                ),
                const SizedBox(height: 16),

              // Reward Gift Switch Container (Near the Top, above Category)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Reward gift (free for members)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text(
                        'Hidden from shop. Members pay nothing.',
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      value: isRewardGift,
                      activeColor: AppTheme.borderColor(context),
                      onChanged: (val) => setState(() {
                        isRewardGift = val;
                        if (!val) giftTierRank = null;
                      }),
                    ),
                    if (isRewardGift) ...[
                      SizedBox(height: 12),
                      Text('Unlocked at Tier *', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildTierChip(1, 'Tier 1', 'Seeker', Icons.star_border_rounded, giftTierRank, (val) => setState(() => giftTierRank = val)),
                          const SizedBox(width: 8),
                          _buildTierChip(2, 'Tier 2', 'Explorer', Icons.explore_rounded, giftTierRank, (val) => setState(() => giftTierRank = val)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildTierChip(3, 'Tier 3', 'Pioneer', Icons.flag_rounded, giftTierRank, (val) => setState(() => giftTierRank = val)),
                          const SizedBox(width: 8),
                          _buildTierChip(4, 'Tier 4', 'Master', Icons.workspace_premium_rounded, giftTierRank, (val) => setState(() => giftTierRank = val)),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (!isRewardGift) ...[
                if (activeCats.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'No categories available. Open Categories to add one.',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    value: activeCats.any((c) => int.tryParse(c['id'].toString()) == selectedCat)
                        ? selectedCat
                        : int.tryParse(activeCats.first['id'].toString()),
                    dropdownColor: AppTheme.card(context),
                    borderRadius: BorderRadius.circular(14),
                    icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.borderColor(context)),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    decoration: _adminInputDeco('Category *'),
                    items: activeCats.map<DropdownMenuItem<int>>((c) {
                      return DropdownMenuItem<int>(
                        value: int.parse(c['id'].toString()),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(getCategoryIcon(c), color: AppTheme.borderColor(context), size: 20),
                            const SizedBox(width: 12),
                            Text(c['name'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => selectedCat = val ?? 0),
                  ),
                const SizedBox(height: 16),
              ],

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                      validator: (v) => AppValidators.validatePrice(v, isRewardGift: isRewardGift),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: _adminInputDeco(
                        isRewardGift ? 'Real value (RM) *' : 'Price (RM) *',
                        suffixIcon: isRewardGift
                            ? IconButton(
                                icon: Icon(Icons.info_outline, color: AppTheme.borderColor(context), size: 20),
                                onPressed: () {
                                  final val = priceCtrl.text.trim();
                                  AppToast.show(
                                    context,
                                    'Members pay nothing. This value is shown as "worth RM ${val.isEmpty ? '0.00' : val}" and on the invoice.',
                                    type: ToastType.info,
                                  );
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: stockCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: AppValidators.validateStock,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: _adminInputDeco('Stock Quantity *'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              Text('Main Product Media', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.2)),
                ),
                child: Column(
                  children: [
                    // Main Photo Row
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: buildProductImage(
                            imageUrl,
                            height: 70,
                            width: 70,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _modernGoldUploadButton(
                            label: 'Upload Main Photo',
                            isUploading: uploading,
                            onPressed: () async {
                              final picker = ImagePicker();
                              final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                              if (pickedFile != null) {
                                setState(() => uploading = true);
                                try {
                                  final file = File(pickedFile.path);
                                  final fileName = '${DateTime.now().millisecondsSinceEpoch}_${pickedFile.name}';
                                  await Supabase.instance.client.storage.from('products').upload(fileName, file);
                                  final publicUrl = Supabase.instance.client.storage.from('products').getPublicUrl(fileName);
                                  setState(() => imageUrl = publicUrl);
                                } catch (e) {
                                  TopToast.show(context, 'Upload failed: $e', type: ToastType.error);
                                } finally {
                                  setState(() => uploading = false);
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Main Color Image Row
                    Row(
                      children: [
                        ClipOval(
                          child: SizedBox(
                            width: 50,
                            height: 50,
                            child: buildProductImage(
                              mainColorImageUrl,
                              height: 50,
                              width: 50,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _modernGoldUploadButton(
                            label: 'Upload Color Image',
                            isUploading: uploadingColorImage,
                            onPressed: () async {
                              final picker = ImagePicker();
                              final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                              if (pickedFile != null) {
                                setState(() => uploadingColorImage = true);
                                try {
                                  final file = File(pickedFile.path);
                                  final fileName = 'color_${DateTime.now().millisecondsSinceEpoch}_${pickedFile.name}';
                                  await Supabase.instance.client.storage.from('products').upload(fileName, file);
                                  final publicUrl = Supabase.instance.client.storage.from('products').getPublicUrl(fileName);
                                  setState(() => mainColorImageUrl = publicUrl);
                                } catch (e) {
                                  TopToast.show(context, 'Upload failed: $e', type: ToastType.error);
                                } finally {
                                  setState(() => uploadingColorImage = false);
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: mainColorNameCtrl,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: _adminInputDeco('Main Color Name (e.g. Standard Color, Red)'),
                    ),
                    const SizedBox(height: 16),
                    FormField<String>(
                      initialValue: model3dCtrl.text,
                      validator: (_) => is360Enabled
                          ? AppValidators.validateGlbUrl(model3dCtrl.text)
                          : null,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                model3dCtrl.text.isEmpty
                                    ? 'No GLB model uploaded'
                                    : model3dCtrl.text.split('/').last,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: model3dCtrl.text.isEmpty
                                      ? Colors.grey[400]
                                      : AppTheme.text(context),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _modernGoldUploadButton(
                                label: 'Upload GLB Model',
                                isUploading: uploadingModel,
                                onPressed: uploadingModel
                                    ? () {}
                                    : () async {
                                        await _uploadGlb(model3dCtrl);
                                        field.didChange(model3dCtrl.text);
                                      },
                              ),
                            ],
                          ),
                          if (_showValidationErrors && field.hasError)
                            Padding(
                              padding: const EdgeInsets.only(left: 12, top: 6),
                              child: Text(field.errorText!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 360° Preview Enable / Unable Button
              Text('360° Interactive Preview Setting', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: is360Enabled ? Color(0xFF4CAF50) : Theme.of(context).colorScheme.error),
                ),
                child: Column(
                  children: [
                    Text(
                      is360Enabled
                          ? 'Enabled · 360° preview available'
                          : 'Disabled · 360° preview unavailable',
                      style: TextStyle(
                        color: is360Enabled ? Color(0xFF4CAF50) : Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: is360Enabled ? Color(0xFF4CAF50) : Colors.grey[800],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.check_circle, size: 18),
                            label: const Text('Enable 360°', style: TextStyle(fontWeight: FontWeight.bold)),
                            onPressed: () {
                              setState(() {
                                is360Enabled = true;
                              });
                              TopToast.show(context, '360° Preview is set to ENABLED', type: ToastType.success);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: !is360Enabled ? Theme.of(context).colorScheme.error : Colors.grey[800],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.cancel, size: 18),
                            label: const Text('Disable 360°', style: TextStyle(fontWeight: FontWeight.bold)),
                            onPressed: () {
                              setState(() {
                                is360Enabled = false;
                              });
                              TopToast.show(context, '360° Preview is set to UNABLE (Disabled)', type: ToastType.warning);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Color Variants & GLB Links
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Color Variants (Must include GLB Link)', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14)),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.borderColor(context).withOpacity(0.15),
                      foregroundColor: AppTheme.borderColor(context),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.5)),
                      ),
                    ),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add Color', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () {
                      setState(() {
                        colorVariants.add({
                          'name': '',
                          'image': '',
                          'color_image': '',
                          'glb_url': '',
                          'nameController': TextEditingController(text: ''),
                          'imageController': TextEditingController(text: ''),
                          'colorImageController': TextEditingController(text: ''),
                          'glbController': TextEditingController(text: ''),
                        });
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...colorVariants.asMap().entries.map((entry) {
                final idx = entry.key;
                final v = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.card(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Color #${idx + 1}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 13)),
                          IconButton(
                            icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error, size: 20),
                            onPressed: () {
                              setState(() {
                                colorVariants.removeAt(idx);
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Variant Item Photo Row
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: buildProductImage(
                              (v['imageController']?.text.trim().isNotEmpty == true)
                                  ? v['imageController']!.text.trim()
                                  : (v['image'] ?? imageUrl),
                              height: 50,
                              width: 50,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _modernGoldUploadButton(
                              label: 'Upload Variant Photo',
                              isUploading: v['uploadingImage'] == true,
                              onPressed: () async {
                                final picker = ImagePicker();
                                final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                                if (pickedFile != null) {
                                  setState(() => v['uploadingImage'] = true);
                                  try {
                                    final file = File(pickedFile.path);
                                    final fileName = 'variant_${DateTime.now().millisecondsSinceEpoch}_${pickedFile.name}';
                                    await Supabase.instance.client.storage.from('products').upload(fileName, file);
                                    final publicUrl = Supabase.instance.client.storage.from('products').getPublicUrl(fileName);
                                    setState(() {
                                      v['image'] = publicUrl;
                                      v['imageController']?.text = publicUrl;
                                    });
                                  } catch (e) {
                                    TopToast.show(context, 'Upload failed: $e', type: ToastType.error);
                                  } finally {
                                    setState(() => v['uploadingImage'] = false);
                                  }
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Variant Swatch Color Image Row
                      Row(
                        children: [
                          ClipOval(
                            child: SizedBox(
                              width: 50,
                              height: 50,
                              child: buildProductImage(
                                (v['colorImageController']?.text.trim().isNotEmpty == true)
                                    ? v['colorImageController']!.text.trim()
                                    : (v['color_image'] ?? mainColorImageUrl),
                                height: 50,
                                width: 50,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _modernGoldUploadButton(
                              label: 'Upload Color Image',
                              isUploading: v['uploadingColor'] == true,
                              onPressed: () async {
                                final picker = ImagePicker();
                                final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                                if (pickedFile != null) {
                                  setState(() => v['uploadingColor'] = true);
                                  try {
                                    final file = File(pickedFile.path);
                                    final fileName = 'swatch_${DateTime.now().millisecondsSinceEpoch}_${pickedFile.name}';
                                    await Supabase.instance.client.storage.from('products').upload(fileName, file);
                                    final publicUrl = Supabase.instance.client.storage.from('products').getPublicUrl(fileName);
                                    setState(() {
                                      v['color_image'] = publicUrl;
                                      v['colorImageController']?.text = publicUrl;
                                    });
                                  } catch (e) {
                                    TopToast.show(context, 'Upload failed: $e', type: ToastType.error);
                                  } finally {
                                    setState(() => v['uploadingColor'] = false);
                                  }
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: v['nameController'],
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        decoration: _adminInputDeco('Color Name (e.g. Ruby Red, Cream) *'),
                      ),
                      const SizedBox(height: 8),
                      const SizedBox(height: 8),
                      Text(
                        (v['glbController'] as TextEditingController).text.isEmpty
                            ? 'Uses main product model'
                            : (v['glbController'] as TextEditingController).text.split('/').last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppTheme.subtext(context), fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: _modernGoldUploadButton(
                          label: 'Upload Variant GLB',
                          isUploading: v['uploadingGlb'] == true,
                          onPressed: v['uploadingGlb'] == true
                              ? () {}
                              : () => _uploadGlb(v['glbController'] as TextEditingController, variant: v),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 16),
              TextFormField(
                controller: descCtrl,
                maxLines: 3,
                validator: AppValidators.validateProductDescription,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                decoration: _adminInputDeco('Product Description *'),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: widthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                      validator: (v) => AppValidators.validateDimension(v, 'Width', max: 1000),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: _adminInputDeco('Width (cm) *'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: heightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                      validator: (v) => AppValidators.validateDimension(v, 'Height', max: 1000),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: _adminInputDeco('Height (cm) *'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: depthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                      validator: (v) => AppValidators.validateDimension(v, 'Depth', max: 1000),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: _adminInputDeco('Depth (cm) *'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                      validator: (v) => AppValidators.validateDimension(v, 'Weight', max: 500),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: _adminInputDeco('Weight (kg) *'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.borderColor(context),
                    foregroundColor: AppTheme.onAccent(context),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                  ),
                  onPressed: saving ? null : _saveProduct,
                  child: saving
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                      : Text(isEdit ? 'Update Product' : 'Save Product', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    ),
  );
}
}

// Full-Page Admin Order Detail Screen
class AdminOrderDetailScreen extends StatefulWidget {
  final Map order;
  final VoidCallback onUpdate;
  final Function(Map) onOpenChat;

  const AdminOrderDetailScreen({
    super.key,
    required this.order,
    required this.onUpdate,
    required this.onOpenChat,
  });

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  late String currentStatus;
  late String selectedStatus;
  late String paymentStatus;
  List items = [];
  bool loading = true;
  bool updatingStatus = false;

  @override
  void initState() {
    super.initState();
    currentStatus = widget.order['status']?.toString().toLowerCase() ?? 'pending';
    selectedStatus = currentStatus;
    paymentStatus = widget.order['payment_status']?.toString().toLowerCase() ?? 'paid';
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final res = await Supabase.instance.client
          .from('order_items')
          .select('*, products(name, image, price, description)')
          .eq('order_id', widget.order['id']);
      String? freshStatus;
      String? freshPaymentStatus;
      try {
        final freshOrder = await Supabase.instance.client
            .from('orders')
            .select('status, payment_status')
            .eq('id', widget.order['id'])
            .maybeSingle();
        if (freshOrder != null) {
          freshStatus = freshOrder['status']?.toString().toLowerCase();
          freshPaymentStatus = freshOrder['payment_status']?.toString().toLowerCase();
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          items = res;
          if (freshStatus != null && freshStatus.isNotEmpty) {
            currentStatus = freshStatus;
            selectedStatus = freshStatus;
            widget.order['status'] = freshStatus;
          }
          if (freshPaymentStatus != null && freshPaymentStatus.isNotEmpty) {
            paymentStatus = freshPaymentStatus;
            widget.order['payment_status'] = freshPaymentStatus;
          }
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  Color _getStatusColor(String? status) {
    if (status == null) return Colors.grey;
    final s = status.toLowerCase();
    if (s == 'active' || s == 'delivered' || s == 'confirmed' || s == 'success' || s == 'shipped') {
      return Color(0xFF4CAF50);
    } else if (s == 'pending' || s == 'processing' || s == 'new') {
      return Color(0xFFFFA726);
    } else if (s == 'suspended' || s == 'inactive' || s == 'cancelled' || s == 'rejected' || s == 'expired') {
      return Color(0xFFE53935);
    }
    return AppTheme.borderColor(context);
  }

  Widget _statusPill(String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _paymentBadge(String pStatus, String method) {
    final cleanMethod = paymentLabel(method);
    final s = pStatus.toLowerCase();
    Color bg;
    Color border;
    Color text;
    String label;

    if (s == 'paid') {
      bg = Color(0xFF4CAF50).withOpacity(0.18);
      border = Color(0xFF4CAF50);
      text = Color(0xFF4CAF50);
      label = 'Paid • $cleanMethod';
    } else if (s == 'refund_required') {
      bg = Color(0xFFFFA726).withOpacity(0.18);
      border = Color(0xFFFFA726);
      text = Color(0xFFFFA726);
      label = 'Refund Required • $cleanMethod';
    } else if (s == 'refunded') {
      bg = Colors.grey.withOpacity(0.2);
      border = Colors.grey;
      text = Colors.grey[300]!;
      label = 'Refunded • $cleanMethod';
    } else {
      bg = Colors.red.withOpacity(0.15);
      border = Colors.red;
      text = Colors.red[300]!;
      label = 'Unpaid • $cleanMethod';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(label, style: TextStyle(color: text, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  List<String> _getValidNextStatuses(String status) {
    final s = status.toLowerCase();
    if (s == 'pending') return ['pending', 'processing'];
    if (s == 'processing') return ['processing', 'shipped'];
    if (s == 'shipped') return ['shipped', 'delivered'];
    return [];
  }

  void _confirmCancelOrder() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cancel Order?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to cancel order #${widget.order['order_number']}?\n\n'
          '• Status will be set to Cancelled.\n'
          '• Items will be returned to stock.\n'
          '• If paid, payment status will become "Refund Required".',
          style: TextStyle(color: Colors.grey[300], fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('No, Keep Order', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final api = Provider.of<ApiService>(context, listen: false);
              final res = await api.cancelOrderAndRefund(widget.order['id']);
              if (mounted) {
                if (res['success'] == true) {
                  setState(() {
                    currentStatus = 'cancelled';
                    selectedStatus = 'cancelled';
                    paymentStatus = res['payment_status'] ?? 'refund_required';
                    widget.order['status'] = 'cancelled';
                    widget.order['payment_status'] = paymentStatus;
                  });
                  widget.onUpdate();
                  TopToast.show(context, res['message'], type: ToastType.success);
                } else {
                  TopToast.show(context, res['message'], type: ToastType.error);
                }
              }
            },
            child: const Text('Yes, Cancel Order', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final perm = Provider.of<PermissionsProvider>(context);
    final canUpdateOrder = perm.can('orders.update');
    final canCancelOrder = perm.can('orders.cancel');
    final canRefundOrder = perm.can('orders.refund');

    final isFinalState = (currentStatus == 'cancelled' || currentStatus == 'delivered');
    final isCancelAllowed = (currentStatus == 'pending' || currentStatus == 'processing');
    final validStatuses = _getValidNextStatuses(currentStatus);

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text('#${o['order_number']}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            alignment: Alignment.center,
            child: _statusPill(currentStatus),
          ),
        ],
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Customer Info Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.card(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.borderColor(context),
                        child: Text(
                          (o['customer_name'] ?? 'M')[0].toUpperCase(),
                          style: TextStyle(color: AppTheme.onAccent(context), fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o['customer_name'] ?? 'Member', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 2),
                            Text('${o['customer_phone'] ?? "N/A"} • ${o['shipping_address'] ?? 'Kuala Lumpur'}', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.borderColor(context)),
                        tooltip: 'Chat with Member',
                        onPressed: () {
                          final int userId = (o['user_id'] as num?)?.toInt() ?? 0;
                          final String name = o['customer_name'] ?? 'Member';
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdminChatScreen(userId: userId, userName: name),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // View E-Invoice Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.borderColor(context)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: Icon(Icons.receipt_long_rounded, color: AppTheme.borderColor(context)),
                    label: Text('View E-Invoice', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 15)),
                    onPressed: () {
                      final fullOrder = Map<String, dynamic>.from(o);
                      fullOrder['items'] = items;
                      fullOrder['status'] = currentStatus;
                      fullOrder['payment_status'] = paymentStatus;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FullScreenInvoiceScreen(order: fullOrder),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),

                const Text('Order Items', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                ...items.map((item) {
                  final p = item['products'] ?? {};
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('${p['name'] ?? 'Furniture'} × ${item['quantity']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                        Text('RM ${item['price']}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 20),

                // Summary & Payment Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Payment Status', style: TextStyle(color: Colors.grey)),
                          const SizedBox(width: 8),
                          Flexible(child: _paymentBadge(paymentStatus, o['payment_method'] ?? 'Wallet')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Delivery', style: TextStyle(color: Colors.grey)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text('RM ${o['delivery_fee'] ?? 50}', style: const TextStyle(color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Voucher Used', style: TextStyle(color: Colors.grey)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: o['voucher_code'] != null && o['voucher_code'].toString().isNotEmpty
                                ? Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.borderColor(context).withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: AppTheme.borderColor(context), width: 1),
                                    ),
                                    child: Text(
                                      '${o['voucher_code']} (${(o['discount_amount'] != null && (o['discount_amount'] as num) > 0) ? "-RM ${o['discount_amount']}" : (o['voucher_discount'] != null ? "-RM ${o['voucher_discount']}" : "Applied")})',
                                      style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 12),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  )
                                : const Text('None', style: TextStyle(color: Colors.white70)),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white24, height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text('RM ${o['total_amount']}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18)),
                            ),
                          ),
                        ],
                      ),
                      if (paymentStatus == 'refund_required' && canRefundOrder) ...[
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Color(0xFFFFA726)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: Icon(Icons.check_circle_outline, color: Color(0xFFFFA726), size: 18),
                            label: Text('Mark as Refunded', style: TextStyle(color: Color(0xFFFFA726), fontWeight: FontWeight.bold)),
                            onPressed: () async {
                              final api = Provider.of<ApiService>(context, listen: false);
                              final res = await api.markOrderAsRefunded(o['id']);
                              if (mounted) {
                                if (res['success'] == true) {
                                  setState(() {
                                    paymentStatus = 'refunded';
                                    o['payment_status'] = 'refunded';
                                  });
                                  widget.onUpdate();
                                  TopToast.show(context, 'Order payment status updated to Refunded', type: ToastType.success);
                                } else {
                                  TopToast.show(context, res['message'] ?? 'Failed to update payment status', type: ToastType.error);
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Status Management
                if (isFinalState) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.card(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _getStatusColor(currentStatus).withOpacity(0.4)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          currentStatus == 'cancelled' ? Icons.cancel_outlined : Icons.check_circle_outline,
                          color: _getStatusColor(currentStatus),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            currentStatus == 'cancelled'
                                ? 'Order is CANCELLED (Final State). Status cannot be modified.'
                                : 'Order is DELIVERED (Final State). Status cannot be modified.',
                            style: TextStyle(
                              color: _getStatusColor(currentStatus),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (canUpdateOrder) ...[
                  const Text('Update Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: validStatuses.contains(selectedStatus) ? selectedStatus : validStatuses.first,
                    isExpanded: true,
                    isDense: true,
                    menuMaxHeight: 280,
                    icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.borderColor(context)),
                    dropdownColor: AppTheme.card(context),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.card(context),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.45))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.6)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.45))),
                    ),
                    selectedItemBuilder: (context) => validStatuses.map((status) {
                      final color = _getStatusColor(status);
                      return Row(
                        children: [
                          Icon(Icons.circle, size: 9, color: color),
                          const SizedBox(width: 10),
                          Text(status.toUpperCase(), style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.w700, fontSize: 13)),
                        ],
                      );
                    }).toList(),
                    items: validStatuses.map((status) {
                      final color = _getStatusColor(status);
                      return DropdownMenuItem<String>(
                        value: status,
                        child: Row(
                          children: [
                            Icon(Icons.circle, size: 9, color: color),
                            const SizedBox(width: 10),
                            Text(status.toUpperCase(), style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedStatus = val);
                    },
                  ),
                  const SizedBox(height: 20),

                  if (isCancelAllowed && canCancelOrder) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Theme.of(context).colorScheme.error),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _confirmCancelOrder,
                            child: Text('Cancel Order', style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.borderColor(context),
                        foregroundColor: AppTheme.onAccent(context),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: updatingStatus
                          ? null
                          : () async {
                              final oldStat = currentStatus.toLowerCase();
                              final newStat = selectedStatus.toLowerCase();

                              // Prevent update if selected status is identical
                              if (newStat == oldStat) {
                                TopToast.show(
                                  context,
                                  'Status is already ${selectedStatus.toUpperCase()}',
                                  type: ToastType.warning,
                                );
                                return;
                              }

                              setState(() => updatingStatus = true);

                              try {
                                final api = Provider.of<ApiService>(context, listen: false);
                                final res = await api.updateOrderStatus(o['id'], selectedStatus, oldStatus: oldStat);

                                if (mounted) {
                                  if (res['success'] == true) {
                                    currentStatus = newStat;
                                    selectedStatus = newStat;
                                    o['status'] = newStat;
                                    widget.onUpdate();
                                    TopToast.show(
                                      context,
                                      'Order status updated to ${newStat.toUpperCase()} by admin.',
                                      type: ToastType.success,
                                    );
                                    Navigator.pop(context, true);
                                  } else {
                                    TopToast.show(
                                      context,
                                      res['message'] ?? 'Failed to update status',
                                      type: ToastType.error,
                                    );
                                  }
                                }
                              } catch (e) {
                                if (mounted) {
                                  TopToast.show(context, 'Failed to update status: $e', type: ToastType.error);
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => updatingStatus = false);
                                }
                              }
                            },
                      child: updatingStatus
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                          : const Text('Save Order Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class AdminChatScreen extends StatefulWidget {
  final int userId;
  final String userName;

  const AdminChatScreen({super.key, required this.userId, required this.userName});

  @override
  State<AdminChatScreen> createState() => _AdminChatScreenState();
}

class _AdminChatScreenState extends State<AdminChatScreen> {
  List messages = [];
  final msgCtrl = TextEditingController();
  final ScrollController _messageScrollController = ScrollController();
  bool loading = true;
  bool _isRefreshing = false;
  bool _progressDialogOpen = false;
  RealtimeChannel? _threadMessagesChannel;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _threadMessagesChannel = Supabase.instance.client
        .channel('admin-chat-${widget.userId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'thread_user_id',
            value: widget.userId,
          ),
          callback: (_) => _loadMessages(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    msgCtrl.dispose();
    _messageScrollController.dispose();
    if (_threadMessagesChannel != null) {
      Supabase.instance.client.removeChannel(_threadMessagesChannel!);
    }
    super.dispose();
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_messageScrollController.hasClients) return;
      _messageScrollController.animateTo(
        _messageScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _refreshAdminChat() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await _loadMessages();
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  void _showProgressDialog(String message) {
    if (!mounted || _progressDialogOpen) return;
    _progressDialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          backgroundColor: colors.surface,
          content: SizedBox(
            width: 220,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(color: colors.primary),
                const SizedBox(height: 16),
                Text(message, textAlign: TextAlign.center, style: TextStyle(color: colors.onSurface)),
              ],
            ),
          ),
        );
      },
    );
  }

  void _hideProgressDialog() {
    if (!_progressDialogOpen || !mounted) return;
    _progressDialogOpen = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  Future<bool> _confirmAttachment(String title, Widget preview) async {
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => AttachmentPreviewScreen(label: title, preview: preview)),
        ) ??
        false;
  }

  void _showAttachmentOptions() {
    final colors = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.collections_rounded, color: colors.primary),
              title: Text('Select photo', style: TextStyle(color: colors.onSurface)),
              onTap: () { Navigator.pop(sheetContext); _pickAdminPhoto(ImageSource.gallery); },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt_rounded, color: colors.primary),
              title: Text('Take photo', style: TextStyle(color: colors.onSurface)),
              onTap: () { Navigator.pop(sheetContext); _pickAdminPhoto(ImageSource.camera); },
            ),
            ListTile(
              leading: Icon(Icons.attach_file_rounded, color: colors.primary),
              title: Text('Upload document', style: TextStyle(color: colors.onSurface)),
              onTap: () { Navigator.pop(sheetContext); _pickAdminDocument(); },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAdminPhoto(ImageSource source) async {
    final photo = await ImagePicker().pickImage(source: source, imageQuality: 85, preferredCameraDevice: CameraDevice.rear);
    if (photo == null) return;
    final confirmed = await _confirmAttachment(
      'Send photo?',
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(photo.path), height: 280, width: double.infinity, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 60)),
      ),
    );
    if (!confirmed) return;
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    final path = '$uid/chat_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _uploadAdminAttachment(
      path: path,
      bytes: await photo.readAsBytes(),
      contentType: 'image/jpeg',
      message: '',
      progressText: 'Sending photo…',
    );
  }

  Future<void> _pickAdminDocument() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'xls', 'xlsx', 'csv'],
    );
    if (result.isEmpty) return;
    final file = result.single;
    final confirmed = await _confirmAttachment(
      'Send document?',
      Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.description_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 12),
        Text(file.name, textAlign: TextAlign.center),
      ]),
    );
    if (!confirmed) return;
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    final extension = (file.extension ?? '').toLowerCase();
    final contentType = switch (extension) {
      'pdf' => 'application/pdf',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls' => 'application/vnd.ms-excel',
      'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'csv' => 'text/csv',
      _ => 'text/plain',
    };
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$uid/chat_${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _uploadAdminAttachment(
      path: path,
      bytes: await file.readAsBytes(),
      contentType: contentType,
      message: 'FILE:${file.name}',
      progressText: 'Sending document…',
    );
  }

  Future<void> _uploadAdminAttachment({
    required String path,
    required Uint8List bytes,
    required String contentType,
    required String message,
    required String progressText,
  }) async {
    _showProgressDialog(progressText);
    try {
      await Supabase.instance.client.storage.from('chat-attachments').uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: contentType),
      );
      final auth = Provider.of<AuthService>(context, listen: false);
      final api = Provider.of<ApiService>(context, listen: false);
      final result = await api.sendMessageForThread(
        senderId: auth.userId,
        threadUserId: widget.userId,
        message: message,
        senderRole: 'staff',
        imageUrl: path,
      );
      if (result['success'] == true) {
        await _loadMessages();
      } else if (mounted) {
        TopToast.show(context, result['message']?.toString() ?? 'Could not send the attachment.', type: ToastType.error);
      }
    } on StorageException catch (error) {
      final text = error.message.toLowerCase().contains('bucket not found')
          ? 'Chat attachment storage is missing. Run the chat attachment SQL migration in Supabase.'
          : 'Could not upload the attachment. Check your connection and try again.';
      if (mounted) TopToast.show(context, text, type: ToastType.error);
    } catch (_) {
      if (mounted) TopToast.show(context, 'Could not send the attachment. Try again.', type: ToastType.error);
    } finally {
      _hideProgressDialog();
    }
  }

  Future<void> _showMessageActions(Map message) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final messageId = (message['id'] as num?)?.toInt();
    if (messageId == null) return;
    final senderId = (message['sender_id'] as num?)?.toInt() ?? -1;
    final isOwnMessage = senderId == auth.userId;
    final colors = Theme.of(context).colorScheme;
    final mode = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: colors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: Icon(Icons.delete_outline, color: colors.primary),
            title: Text('Delete for me', style: TextStyle(color: colors.onSurface)),
            onTap: () => Navigator.pop(sheetContext, 'me'),
          ),
          if (isOwnMessage)
            ListTile(
              leading: Icon(Icons.delete_forever, color: colors.error),
              title: Text('Delete for everyone', style: TextStyle(color: colors.error)),
              onTap: () => Navigator.pop(sheetContext, 'everyone'),
            ),
        ]),
      ),
    );
    if (mode == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(dialogContext).colorScheme.surface,
        title: const Text('Delete message?'),
        content: Text(mode == 'everyone' ? 'This message will be removed for everyone.' : 'This message will be hidden from your chat.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _showProgressDialog('Deleting message…');
    try {
      final api = Provider.of<ApiService>(context, listen: false);
      final result = await api.deleteMessage(messageId: messageId, userId: auth.userId, mode: mode);
      if (result['success'] == true) {
        await _loadMessages();
      } else if (mounted) {
        TopToast.show(context, result['message']?.toString() ?? 'Could not delete the message.', type: ToastType.error);
      }
    } catch (_) {
      if (mounted) TopToast.show(context, 'Could not delete the message. Try again.', type: ToastType.error);
    } finally {
      _hideProgressDialog();
    }
  }

  Future<void> _loadMessages() async {
    final api = Provider.of<ApiService>(context, listen: false);
    try {
      final res = await api.getMessagesForThread(widget.userId, isStaff: true);
      try {
        await Supabase.instance.client
            .from('messages')
            .update({'is_read': true})
            .eq('thread_user_id', widget.userId)
            .eq('sender_role', 'member')
            .eq('is_read', false);
      } catch (error) {
        debugPrint('Could not mark member messages as read: $error');
      }

      if (mounted) {
        setState(() {
          messages = res;
          loading = false;
        });
        _scrollToLatest();
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _openAdminAttachment(String url, String fileName) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode < 200 || response.statusCode >= 300) throw Exception('Download failed');
      final tempDir = await getTemporaryDirectory();
      final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final file = File('${tempDir.path}/$safeName');
      await file.writeAsBytes(response.bodyBytes, flush: true);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        TopToast.show(context, 'No app is available to open this document.', type: ToastType.warning);
      }
    } catch (_) {
      if (mounted) TopToast.show(context, 'Could not open the attachment.', type: ToastType.error);
    }
  }

  Future<void> _send([String? customText]) async {
    final textToSend = (customText ?? msgCtrl.text).trim();
    if (textToSend.isEmpty) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);

    await api.sendMessageForThread(
      senderId: auth.userId,
      threadUserId: widget.userId,
      message: textToSend,
      senderRole: 'staff',
    );
    msgCtrl.clear();
    _loadMessages();
  }

  String _formatMsgTime(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $ampm';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final perm = Provider.of<PermissionsProvider>(context);
    final canReply = perm.can('messages.reply');

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(widget.userName, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            tooltip: 'Refresh messages',
            onPressed: _isRefreshing ? null : _refreshAdminChat,
            icon: _isRefreshing
                ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.borderColor(context)))
                : Icon(Icons.refresh_rounded, color: AppTheme.borderColor(context)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                : messages.isEmpty
                    ? Center(child: Text('No messages yet', style: TextStyle(color: Colors.grey[400])))
                    : ListView.builder(
                        controller: _messageScrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (_, i) {
                          final m = messages[i];
                          final senderRole = m['sender_role']?.toString().toLowerCase() ?? 'member';
                          final isMe = senderRole == 'staff';
                          final imageUrl = m['_attachment_url']?.toString() ?? m['image_url']?.toString();
                          final messageText = m['message']?.toString() ?? '';
                          final isDocument = messageText.startsWith('FILE:');
                          final fileName = isDocument ? messageText.substring(5) : '';
                          final orderData = m['orders'];

                          final isDeleted = m['deleted_for_everyone'] == true;
                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: GestureDetector(
                              onLongPress: canReply && !isDeleted ? () => _showMessageActions(m) : null,
                              child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                              decoration: BoxDecoration(
                                color: isMe ? AppTheme.borderColor(context).withOpacity(0.25) : AppTheme.card(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: isMe ? AppTheme.borderColor(context) : Colors.grey[800]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (orderData is Map) ...[
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.black26,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Order #${orderData['order_number'] ?? orderData['id']}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 12)),
                                          Text('Total: RM ${(orderData['total_amount'] as num?)?.toStringAsFixed(2) ?? '0.00'} • ${orderData['status']?.toString().toUpperCase() ?? 'PENDING'}', style: TextStyle(color: Colors.grey[400], fontSize: 10)),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (imageUrl != null && imageUrl.isNotEmpty && isDocument)
                                    InkWell(
                                      onTap: () => _openAdminAttachment(imageUrl, fileName),
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 6),
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8)),
                                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                                          Icon(Icons.description_outlined, color: AppTheme.borderColor(context)),
                                          const SizedBox(width: 8),
                                          Flexible(child: Text(fileName, style: TextStyle(color: AppTheme.text(context)), maxLines: 2, overflow: TextOverflow.ellipsis)),
                                          const SizedBox(width: 6),
                                          Icon(Icons.download_rounded, size: 18, color: AppTheme.borderColor(context)),
                                        ]),
                                      ),
                                    )
                                  else if (imageUrl != null && imageUrl.isNotEmpty) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(imageUrl, height: 150, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Text('[Image Failed]', style: TextStyle(color: Colors.red))),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  if (isDeleted)
                                    Text('This message was deleted', style: TextStyle(color: Colors.grey[400], fontStyle: FontStyle.italic))
                                  else if (!isDocument && messageText.isNotEmpty)
                                    _buildAdminMsgContent(messageText, isMe),
                                  const SizedBox(height: 4),
                                  Text(_formatMsgTime(m['created_at']), style: TextStyle(fontSize: 10, color: Colors.grey[400])),
                                ],
                              ),
                            ),
                            ),
                          );
                        },
                      ),
          ),
          if (!canReply)
            Container(
              padding: const EdgeInsets.all(14),
              width: double.infinity,
              color: AppTheme.card(context),
              child: const Text('View only', style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              color: AppTheme.card(context),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Attach photo or document',
                    icon: Icon(Icons.add_rounded, color: AppTheme.borderColor(context)),
                    onPressed: _showAttachmentOptions,
                  ),
                  Expanded(
                    child: TextField(
                      controller: msgCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(hintText: 'Reply to member...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton(icon: Icon(Icons.send_rounded, color: AppTheme.borderColor(context)), onPressed: () => _send()),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void showFullScreenImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(child: url.startsWith('http') ? Image.network(url) : Image.file(File(url))),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showVideoPreview(BuildContext context, String url) {
    TopToast.show(context, 'Video preview: $url', type: ToastType.success);
  }

  void showDocumentPreview(BuildContext context, String name, String url) {
    TopToast.show(context, 'Document: $name', type: ToastType.success);
  }

  Widget _fallbackImg() {
    return Container(
      height: 140,
      width: 200,
      color: Colors.grey[800],
      child: Center(child: Icon(Icons.image_outlined, color: AppTheme.borderColor(context), size: 40)),
    );
  }

  Widget _buildAdminMsgContent(String rawMsg, bool isMe) {
    if (rawMsg.startsWith('[AUDIO]')) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mic_rounded, color: AppTheme.borderColor(context), size: 20),
          SizedBox(width: 8),
          Text('Voice Note', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      );
    } else if (rawMsg.startsWith('[IMAGE]')) {
      final imgUrl = rawMsg.replaceAll('[IMAGE]', '').trim();
      final isLocal = !imgUrl.startsWith('http');
      return GestureDetector(
        onTap: () => showFullScreenImage(context, imgUrl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  isLocal
                      ? Image.file(File(imgUrl), height: 160, width: 200, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallbackImg())
                      : Image.network(imgUrl, height: 160, width: 200, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallbackImg()),
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                      child: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else if (rawMsg.startsWith('[VIDEO]')) {
      final videoUrl = rawMsg.replaceAll('[VIDEO]', '').trim();
      return GestureDetector(
        onTap: () => showVideoPreview(context, videoUrl),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_circle_fill_rounded, color: AppTheme.borderColor(context), size: 28),
            SizedBox(width: 8),
            Text('Video Attachment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    } else if (rawMsg.startsWith('[DOCUMENT]')) {
      final parts = rawMsg.replaceAll('[DOCUMENT]', '').trim().split('|');
      final name = parts[0];
      final url = parts.length > 1 ? parts[1] : '';
      return GestureDetector(
        onTap: () => showDocumentPreview(context, name, url),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.article_rounded, color: Color(0xFF7C4DFF), size: 28),
            const SizedBox(width: 8),
            Flexible(
              child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
    }
    return Text(rawMsg, style: const TextStyle(color: Colors.white));
  }

}

class AdminVoucherScreen extends StatefulWidget {
  const AdminVoucherScreen({super.key});

  @override
  State<AdminVoucherScreen> createState() => _AdminVoucherScreenState();
}

class _AdminVoucherScreenState extends State<AdminVoucherScreen> {
  List<Map<String, dynamic>> vouchers = [];
  bool loading = true;
  String discountType = '% Off';
  final codeCtrl = TextEditingController();
  final valueCtrl = TextEditingController();
  final minSpendCtrl = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    valueCtrl.dispose();
    minSpendCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadVouchers() async {
    try {
      final res = await Supabase.instance.client.from('vouchers').select().order('created_at', ascending: false);
      if (res is List) {
        setState(() {
          vouchers = List<Map<String, dynamic>>.from(res);
          loading = false;
        });
      }
    } catch (e) {
      setState(() {
        vouchers = [
          {'id': 1, 'code': 'YAALLAH', 'discount_type': 'RM Off', 'value': 'RM 50', 'min_spend': 'RM 100', 'is_active': true},
          {'id': 2, 'code': 'WELCOME10', 'discount_type': '% Off', 'value': '10%', 'min_spend': 'RM 100', 'is_active': true},
          {'id': 3, 'code': 'NESTMEMBER', 'discount_type': 'RM Off', 'value': 'RM 30', 'min_spend': 'RM 200', 'is_active': true},
          {'id': 4, 'code': 'FREESHIP', 'discount_type': 'Free delivery', 'value': 'Free', 'min_spend': 'RM 150', 'is_active': true},
        ];
        loading = false;
      });
    }
  }

  void _confirmDeleteVoucher(Map<String, dynamic> v) {
    final String code = v['code'] ?? 'Voucher';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: const Text('Delete Voucher', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to delete voucher "$code"? Users will no longer be able to use this voucher.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                if (v['id'] != null) {
                  await Supabase.instance.client.from('vouchers').delete().eq('id', v['id']);
                } else if (v['code'] != null) {
                  await Supabase.instance.client.from('vouchers').delete().eq('code', v['code']);
                }
              } catch (e) {
                debugPrint('Delete voucher error: $e');
              }
              setState(() {
                vouchers.removeWhere((item) => (item['id'] != null && item['id'] == v['id']) || item['code'] == v['code']);
              });
              if (!mounted) return;
              TopToast.show(context, 'Voucher "$code" deleted successfully', type: ToastType.success);
            },
          ),
        ],
      ),
    );
  }

  void _openEditVoucherModal(Map<String, dynamic> v) {
    final model = VoucherModel.fromMap(v);
    final editCodeCtrl = TextEditingController(text: model.code);
    String editDiscountType = model.discountType == VoucherType.percentage
        ? '% Off'
        : (model.discountType == VoucherType.freeShipping ? 'Free delivery' : 'RM Off');
    final editValueCtrl = TextEditingController(
      text: model.discountValue > 0
          ? (model.discountValue == model.discountValue.truncateToDouble()
              ? model.discountValue.toInt().toString()
              : model.discountValue.toStringAsFixed(2))
          : '50',
    );
    final editMinSpendCtrl = TextEditingController(
      text: model.minSpend == model.minSpend.truncateToDouble()
          ? model.minSpend.toInt().toString()
          : model.minSpend.toStringAsFixed(2),
    );
    bool editIsActive = v['is_active'] == true || v['is_active'] == 1 || v['is_active'] == 'true';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            String getEditPreviewText() {
              final code = editCodeCtrl.text.trim().toUpperCase();
              final codeDisplay = code.isEmpty ? 'CODE' : code;
              final minSpendNum = double.tryParse(editMinSpendCtrl.text.trim()) ?? 0.0;
              final minSpendText = minSpendNum > 0 ? 'Min Spend RM ${minSpendNum.toStringAsFixed(0)}' : 'No Min Spend';

              if (editDiscountType == '% Off') {
                final valNum = double.tryParse(editValueCtrl.text.trim()) ?? 0.0;
                return '$codeDisplay: ${valNum.toStringAsFixed(0)}% Off • $minSpendText';
              } else if (editDiscountType == 'RM Off') {
                final valNum = double.tryParse(editValueCtrl.text.trim()) ?? 0.0;
                return '$codeDisplay: RM ${valNum.toStringAsFixed(0)} Off • $minSpendText';
              } else {
                return '$codeDisplay: Free Delivery • $minSpendText';
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Edit Voucher (${model.code})',
                        style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 20),

                  TextField(
                    controller: editCodeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Voucher Code',
                      labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 13),
                      filled: true,
                      fillColor: Color(0xFF25201B),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                    ),
                  ),
                  SizedBox(height: 14),

                  Text('Discount Type', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(
                    children: ['% Off', 'RM Off', 'Free delivery'].map((type) {
                      final selected = editDiscountType == type;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(type),
                          selected: selected,
                          selectedColor: AppTheme.borderColor(context),
                          backgroundColor: Color(0xFF25201B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: selected ? AppTheme.borderColor(context) : Colors.grey[700]!),
                          ),
                          labelStyle: TextStyle(
                            color: selected ? Colors.black : Colors.white,
                            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setSheetState(() {
                              editDiscountType = type;
                              if (type == 'Free delivery') {
                                editValueCtrl.text = '50';
                              }
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: editValueCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          enabled: editDiscountType != 'Free delivery',
                          style: const TextStyle(color: Colors.white),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: InputDecoration(
                            labelText: editDiscountType == '% Off' ? 'Discount (%)' : (editDiscountType == 'RM Off' ? 'Discount (RM)' : 'Delivery Fee Waived'),
                            labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 13),
                            prefixText: editDiscountType == 'RM Off' ? 'RM ' : null,
                            suffixText: editDiscountType == '% Off' ? '%' : null,
                            prefixStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                            suffixStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                            filled: true,
                            fillColor: Color(0xFF25201B),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: editMinSpendCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: Colors.white),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Min Spend (RM)',
                            labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 13),
                            prefixText: 'RM ',
                            prefixStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                            filled: true,
                            fillColor: Color(0xFF25201B),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  SwitchListTile(
                    title: const Text('Voucher Active Status', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                    value: editIsActive,
                    activeColor: AppTheme.borderColor(context),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setSheetState(() => editIsActive = val),
                  ),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor(context).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.preview_rounded, color: AppTheme.borderColor(context), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Preview: ${getEditPreviewText()}',
                            style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.borderColor(context),
                        foregroundColor: AppTheme.onAccent(context),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final newCode = editCodeCtrl.text.trim().toUpperCase();
                        if (newCode.isEmpty) {
                          TopToast.show(context, 'Please enter a voucher code', type: ToastType.warning);
                          return;
                        }

                        // Check duplicate code (excluding current voucher)
                        final isDup = vouchers.any((item) {
                          if (v['id'] != null && item['id'] == v['id']) return false;
                          if (v['code'] != null && item['code'] == v['code']) return false;
                          return (item['code']?.toString().toUpperCase() ?? '') == newCode;
                        });

                        if (isDup) {
                          TopToast.show(context, 'Voucher code "$newCode" is already in use.', type: ToastType.error);
                          return;
                        }

                        double? valNum;
                        if (editDiscountType != 'Free delivery') {
                          valNum = double.tryParse(editValueCtrl.text.trim());
                          if (valNum == null || valNum <= 0) {
                            TopToast.show(context, 'Please enter a valid positive discount value', type: ToastType.warning);
                            return;
                          }
                          if (editDiscountType == '% Off' && valNum > 100) {
                            TopToast.show(context, 'Percentage discount cannot exceed 100%', type: ToastType.warning);
                            return;
                          }
                        }

                        final minSpendText = editMinSpendCtrl.text.trim();
                        final minSpendNum = minSpendText.isEmpty ? 0.0 : double.tryParse(minSpendText);
                        if (minSpendNum == null || minSpendNum < 0) {
                          TopToast.show(context, 'Minimum spend cannot be negative', type: ToastType.warning);
                          return;
                        }

                        VoucherType vType;
                        if (editDiscountType == '% Off') {
                          vType = VoucherType.percentage;
                        } else if (editDiscountType == 'Free delivery') {
                          vType = VoucherType.freeShipping;
                        } else {
                          vType = VoucherType.fixed;
                        }

                        final updatedModel = VoucherModel(
                          id: v['id'] is num ? (v['id'] as num).toInt() : null,
                          code: newCode,
                          discountType: vType,
                          discountValue: valNum ?? 50.0,
                          minSpend: minSpendNum,
                          isActive: editIsActive,
                        );

                        final dbPayload = updatedModel.toDbMap();

                        try {
                          if (v['id'] != null) {
                            await Supabase.instance.client.from('vouchers').update(dbPayload).eq('id', v['id']);
                          } else if (v['code'] != null) {
                            await Supabase.instance.client.from('vouchers').update(dbPayload).eq('code', v['code']);
                          }
                        } catch (e) {
                          if (mounted) {
                            TopToast.show(context, 'Could not save voucher: $e', type: ToastType.error);
                          }
                          return;
                        }

                        setState(() {
                          v['code'] = newCode;
                          v['discount_type'] = dbPayload['discount_type'];
                          v['value'] = dbPayload['value'];
                          v['min_spend'] = dbPayload['min_spend'];
                          v['is_active'] = editIsActive;
                        });

                        Navigator.pop(sheetCtx);
                        if (!mounted) return;
                        TopToast.show(context, 'Voucher "$newCode" updated successfully!', type: ToastType.success);
                      },
                      child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _createVoucher() async {
    final code = codeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      TopToast.show(context, 'Please enter a voucher code', type: ToastType.warning);
      return;
    }

    // Check duplicate code
    final isDuplicate = vouchers.any((v) => (v['code']?.toString().toUpperCase() ?? '') == code);
    if (isDuplicate) {
      TopToast.show(context, 'Voucher code "$code" already exists. Please use another code.', type: ToastType.error);
      return;
    }

    double? valNum;
    if (discountType != 'Free delivery') {
      valNum = double.tryParse(valueCtrl.text.trim());
      if (valNum == null || valNum <= 0) {
        TopToast.show(context, 'Please enter a valid positive discount value', type: ToastType.warning);
        return;
      }
      if (discountType == '% Off' && valNum > 100) {
        TopToast.show(context, 'Percentage discount cannot exceed 100%', type: ToastType.warning);
        return;
      }
    }

    final minSpendText = minSpendCtrl.text.trim();
    final minSpendNum = minSpendText.isEmpty ? 0.0 : double.tryParse(minSpendText);
    if (minSpendNum == null || minSpendNum < 0) {
      TopToast.show(context, 'Minimum spend cannot be negative', type: ToastType.warning);
      return;
    }

    VoucherType vType;
    if (discountType == '% Off') {
      vType = VoucherType.percentage;
    } else if (discountType == 'Free delivery') {
      vType = VoucherType.freeShipping;
    } else {
      vType = VoucherType.fixed;
    }

    final voucherModel = VoucherModel(
      code: code,
      discountType: vType,
      discountValue: valNum ?? 50.0,
      minSpend: minSpendNum,
      isActive: true,
    );

    final dbPayload = voucherModel.toDbMap();

    try {
      await Supabase.instance.client.from('vouchers').insert(dbPayload);
      try {
        await Supabase.instance.client.from('notifications').insert({
          'title': 'New Promo Voucher: $code',
          'body': 'Use code $code to get ${voucherModel.getFormattedValueText()} off your next purchase!',
        });
      } catch (_) {}

      codeCtrl.clear();
      valueCtrl.clear();
      minSpendCtrl.text = '0';
      _loadVouchers();
      if (!mounted) return;
      TopToast.show(context, 'Voucher $code created & broadcasted successfully!', type: ToastType.success);
    } catch (e) {
      if (!mounted) return;
      TopToast.show(context, 'Could not create voucher: $e', type: ToastType.error);
    }
  }

  Widget _buildVoucherCardItem(Map<String, dynamic> v) {
    final model = VoucherModel.fromMap(v);
    bool isActive = v['is_active'] == true || v['is_active'] == 1 || v['is_active'] == 'true';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isActive ? AppTheme.borderColor(context).withOpacity(0.3) : Colors.grey.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isActive ? AppTheme.borderColor(context).withOpacity(0.15) : Colors.grey.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              model.discountType == VoucherType.freeShipping ? Icons.local_shipping : Icons.confirmation_number,
              color: isActive ? AppTheme.borderColor(context) : Colors.grey,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        model.code,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: isActive ? Colors.green : Colors.red),
                      ),
                      child: Text(
                        isActive ? 'ACTIVE' : 'DISABLED',
                        style: TextStyle(
                          color: isActive ? Colors.green : Colors.redAccent,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${model.getFormattedValueText()} • Min spend RM ${model.minSpend.toStringAsFixed(0)}',
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _openEditVoucherModal(v),
                child: Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.edit_outlined, color: AppTheme.borderColor(context), size: 20),
                ),
              ),
              Transform.scale(
                scale: 0.8,
                child: Switch(
                  value: isActive,
                  activeColor: AppTheme.borderColor(context),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: (val) async {
                    setState(() => v['is_active'] = val);
                    try {
                      if (v['id'] != null) {
                        await Supabase.instance.client.from('vouchers').update({'is_active': val}).eq('id', v['id']);
                      } else if (v['code'] != null) {
                        await Supabase.instance.client.from('vouchers').update({'is_active': val}).eq('code', v['code']);
                      }
                    } catch (_) {}
                  },
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _confirmDeleteVoucher(v),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openCreateVoucherModal() {
    final sheetCodeCtrl = TextEditingController();
    String sheetDiscountType = '% Off';
    final sheetValueCtrl = TextEditingController();
    final sheetMinSpendCtrl = TextEditingController(text: '0');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            String getSheetPreviewText() {
              final code = sheetCodeCtrl.text.trim().toUpperCase();
              final codeDisplay = code.isEmpty ? 'CODE' : code;
              final minSpendNum = double.tryParse(sheetMinSpendCtrl.text.trim()) ?? 0.0;
              final minSpendText = minSpendNum > 0 ? 'Min Spend RM ${minSpendNum.toStringAsFixed(0)}' : 'No Min Spend';

              if (sheetDiscountType == '% Off') {
                final valNum = double.tryParse(sheetValueCtrl.text.trim()) ?? 0.0;
                return '$codeDisplay: ${valNum.toStringAsFixed(0)}% Off • $minSpendText';
              } else if (sheetDiscountType == 'RM Off') {
                final valNum = double.tryParse(sheetValueCtrl.text.trim()) ?? 0.0;
                return '$codeDisplay: RM ${valNum.toStringAsFixed(0)} Off • $minSpendText';
              } else {
                return '$codeDisplay: Free Delivery • $minSpendText';
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Create New Voucher',
                        style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 20),

                  TextField(
                    controller: sheetCodeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Voucher Code (e.g. SAVE50)',
                      labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 13),
                      filled: true,
                      fillColor: Color(0xFF25201B),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                    ),
                  ),
                  SizedBox(height: 14),

                  Text('Discount Type', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(
                    children: ['% Off', 'RM Off', 'Free delivery'].map((type) {
                      final selected = sheetDiscountType == type;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(type),
                          selected: selected,
                          selectedColor: AppTheme.borderColor(context),
                          backgroundColor: Color(0xFF25201B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: selected ? AppTheme.borderColor(context) : Colors.grey[700]!),
                          ),
                          labelStyle: TextStyle(
                            color: selected ? Colors.black : Colors.white,
                            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setSheetState(() {
                              sheetDiscountType = type;
                              if (type == 'Free delivery') {
                                sheetValueCtrl.text = '50';
                              }
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: sheetValueCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          enabled: sheetDiscountType != 'Free delivery',
                          style: const TextStyle(color: Colors.white),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: InputDecoration(
                            labelText: sheetDiscountType == '% Off' ? 'Discount (%)' : (sheetDiscountType == 'RM Off' ? 'Discount (RM)' : 'Delivery Fee Waived'),
                            labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 13),
                            prefixText: sheetDiscountType == 'RM Off' ? 'RM ' : null,
                            suffixText: sheetDiscountType == '% Off' ? '%' : null,
                            prefixStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                            suffixStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                            filled: true,
                            fillColor: Color(0xFF25201B),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: sheetMinSpendCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: Colors.white),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Min Spend (RM)',
                            labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 13),
                            prefixText: 'RM ',
                            prefixStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                            filled: true,
                            fillColor: Color(0xFF25201B),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor(context).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.preview_rounded, color: AppTheme.borderColor(context), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Preview: ${getSheetPreviewText()}',
                            style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.borderColor(context),
                        foregroundColor: AppTheme.onAccent(context),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final code = sheetCodeCtrl.text.trim().toUpperCase();
                        if (code.isEmpty) {
                          TopToast.show(context, 'Please enter a voucher code', type: ToastType.warning);
                          return;
                        }

                        final isDuplicate = vouchers.any((v) => (v['code']?.toString().toUpperCase() ?? '') == code);
                        if (isDuplicate) {
                          TopToast.show(context, 'Voucher code "$code" already exists.', type: ToastType.error);
                          return;
                        }

                        double? valNum;
                        if (sheetDiscountType != 'Free delivery') {
                          valNum = double.tryParse(sheetValueCtrl.text.trim());
                          if (valNum == null || valNum <= 0) {
                            TopToast.show(context, 'Please enter a valid positive discount value', type: ToastType.warning);
                            return;
                          }
                          if (sheetDiscountType == '% Off' && valNum > 100) {
                            TopToast.show(context, 'Percentage discount cannot exceed 100%', type: ToastType.warning);
                            return;
                          }
                        }

                        final minSpendText = sheetMinSpendCtrl.text.trim();
                        final minSpendNum = minSpendText.isEmpty ? 0.0 : double.tryParse(minSpendText);
                        if (minSpendNum == null || minSpendNum < 0) {
                          TopToast.show(context, 'Minimum spend cannot be negative', type: ToastType.warning);
                          return;
                        }

                        VoucherType vType;
                        if (sheetDiscountType == '% Off') {
                          vType = VoucherType.percentage;
                        } else if (sheetDiscountType == 'Free delivery') {
                          vType = VoucherType.freeShipping;
                        } else {
                          vType = VoucherType.fixed;
                        }

                        final voucherModel = VoucherModel(
                          code: code,
                          discountType: vType,
                          discountValue: valNum ?? 50.0,
                          minSpend: minSpendNum,
                          isActive: true,
                        );

                        final dbPayload = voucherModel.toDbMap();

                        try {
                          await Supabase.instance.client.from('vouchers').insert(dbPayload);
                          try {
                            await Supabase.instance.client.from('notifications').insert({
                              'title': 'New Promo Voucher: $code',
                              'body': 'Use code $code to get ${voucherModel.getFormattedValueText()} off your next purchase!',
                            });
                          } catch (_) {}

                          _loadVouchers();
                          Navigator.pop(sheetCtx);
                          if (!mounted) return;
                          TopToast.show(context, 'Voucher $code created successfully!', type: ToastType.success);
                        } catch (e) {
                          if (mounted) {
                            TopToast.show(context, 'Could not create voucher: $e', type: ToastType.error);
                          }
                        }
                      },
                      child: const Text('Create Voucher', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _getPreviewText() {
    final code = codeCtrl.text.trim().toUpperCase();
    final codeDisplay = code.isEmpty ? 'CODE' : code;
    final minSpendNum = double.tryParse(minSpendCtrl.text.trim()) ?? 0.0;
    final minSpendText = minSpendNum > 0 ? 'Min Spend RM ${minSpendNum.toStringAsFixed(0)}' : 'No Min Spend';

    if (discountType == '% Off') {
      final valNum = double.tryParse(valueCtrl.text.trim()) ?? 0.0;
      return '$codeDisplay: ${valNum.toStringAsFixed(0)}% Off • $minSpendText';
    } else if (discountType == 'RM Off') {
      final valNum = double.tryParse(valueCtrl.text.trim()) ?? 0.0;
      return '$codeDisplay: RM ${valNum.toStringAsFixed(0)} Off • $minSpendText';
    } else {
      return '$codeDisplay: Free Delivery • $minSpendText';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text('Vouchers & Promotions', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.borderColor(context),
        foregroundColor: AppTheme.onAccent(context),
        elevation: 4,
        icon: Icon(Icons.add_circle, color: AppTheme.onAccent(context)),
        label: const Text('New Voucher', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: _openCreateVoucherModal,
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Top Action Card to Create Voucher
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 20),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.borderColor(context),
                      foregroundColor: AppTheme.onAccent(context),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: Icon(Icons.add_circle_outline, color: AppTheme.onAccent(context), size: 20),
                    label: const Text('Create New Voucher', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    onPressed: _openCreateVoucherModal,
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Active Vouchers', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('${vouchers.length} Total', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                if (vouchers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No vouchers found. Click "Create New Voucher" above to add one!', style: TextStyle(color: Colors.grey)),
                  )
                else
                  ...vouchers.map((v) => _buildVoucherCardItem(v)),

                const SizedBox(height: 80), // Padding for FAB
              ],
            ),
    );
  }
}

String _parseFunctionError(dynamic e) {
  try {
    if (e is FunctionException) {
      debugPrint('FunctionException status: ${e.status}, details: ${e.details}');
      final d = e.details;
      if (d is Map && d['error'] != null) {
        return d['error'].toString();
      }
      if (d != null) {
        return d.toString();
      }
      return 'Request failed (${e.status})';
    }
    final dyn = e as dynamic;
    try {
      final status = dyn.status;
      final details = dyn.details;
      debugPrint('Function error status: $status, details: $details');
      if (details is Map && details['error'] != null) {
        return details['error'].toString();
      }
      if (details != null) {
        return details.toString();
      }
    } catch (_) {}

    final errStr = e.toString();
    debugPrint('manage-staff error: $errStr');
    return errStr;
  } catch (_) {
    return e.toString();
  }
}

class AdminStaffScreen extends StatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  State<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends State<AdminStaffScreen> {
  List staffList = [];
  bool loading = true;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All'; // 'All', 'Manager', 'Support Lead', 'Staff', 'Disabled'
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _loadStaff();
    _subscribeRealtime();
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _subscribeRealtime() {
    try {
      _realtimeChannel = Supabase.instance.client
          .channel('public:users:staff')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'users',
            callback: (_) => _loadStaff(),
          )
          .subscribe();
    } catch (e) {
      debugPrint('Realtime error: $e');
    }
  }

  Future<void> _loadStaff() async {
    try {
      final res = await Supabase.instance.client
          .from('users')
          .select()
          .neq('role', 'member')
          .order('created_at', ascending: true);
      if (mounted) {
        setState(() {
          staffList = res;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        TopToast.show(context, 'Failed to load staff list: $e', type: ToastType.error);
      }
    }
  }

  void _navigateToAddStaff() {
    final auth = Provider.of<AuthService>(context, listen: false);
    final userRole = (auth.user?['role'] ?? '').toString().toLowerCase();
    final userEmail = (auth.user?['email'] ?? '').toString().toLowerCase();
    final isOwner = userRole == 'owner' || userRole == 'admin' || userEmail == 'admin@urbannest.com';

    if (!isOwner) {
      TopToast.show(context, "You don't have permission to manage staff. Contact the store owner.", type: ToastType.error);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddStaffScreen(
          onSave: _loadStaff,
        ),
      ),
    );
  }

  void _showEditRoleSheet(Map staff) {
    final String currentRoleRaw = (staff['role'] ?? 'staff').toString().toLowerCase();
    String selectedRoleDisplay = 'Staff';
    if (currentRoleRaw == 'manager') selectedRoleDisplay = 'Manager';
    if (currentRoleRaw == 'support_lead' || currentRoleRaw == 'support lead') selectedRoleDisplay = 'Support Lead';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppTheme.borderColor(context), width: 1.5),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            bool isSaving = false;
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Edit Role: ${staff['name'] ?? 'Staff'}',
                        style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Select Role & Permissions:', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _roleChoiceTile(
                    title: 'Manager',
                    desc: 'Full access to dashboard, reports, products, orders, messages, vouchers, banners, rewards, and members.',
                    value: 'Manager',
                    groupValue: selectedRoleDisplay,
                    onSelect: (val) => setModalState(() => selectedRoleDisplay = val),
                  ),
                  const SizedBox(height: 8),
                  _roleChoiceTile(
                    title: 'Support Lead',
                    desc: 'View products, manage order statuses, reply to messages, and view members.',
                    value: 'Support Lead',
                    groupValue: selectedRoleDisplay,
                    onSelect: (val) => setModalState(() => selectedRoleDisplay = val),
                  ),
                  const SizedBox(height: 8),
                  _roleChoiceTile(
                    title: 'Staff',
                    desc: 'View products, orders, and messages.',
                    value: 'Staff',
                    groupValue: selectedRoleDisplay,
                    onSelect: (val) => setModalState(() => selectedRoleDisplay = val),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.borderColor(context),
                        foregroundColor: AppTheme.onAccent(context),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              setModalState(() => isSaving = true);
                              final roleCode = selectedRoleDisplay == 'Support Lead'
                                  ? 'support_lead'
                                  : selectedRoleDisplay.toLowerCase();
                              try {
                                final response = await Supabase.instance.client.functions.invoke(
                                  'manage-staff',
                                  body: {
                                    'action': 'set_role',
                                    'staffId': staff['id'],
                                    'role': roleCode,
                                  },
                                );
                                final data = response.data;
                                if (response.status == 200 && (data is Map && data['ok'] == true)) {
                                  if (mounted) {
                                    Navigator.pop(context);
                                    TopToast.show(context, 'Role updated successfully', type: ToastType.success);
                                    _loadStaff();
                                  }
                                } else {
                                  final err = (data is Map && data['error'] != null)
                                      ? data['error'].toString()
                                      : 'Failed to update role';
                                  if (mounted) TopToast.show(context, err, type: ToastType.error);
                                }
                              } catch (e) {
                                final msg = _parseFunctionError(e);
                                if (mounted) TopToast.show(context, msg, type: ToastType.error);
                              } finally {
                                if (mounted) setModalState(() => isSaving = false);
                              }
                            },
                      child: isSaving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                          : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _roleChoiceTile({
    required String title,
    required String desc,
    required String value,
    required String groupValue,
    required ValueChanged<String> onSelect,
  }) {
    final isSelected = value == groupValue;
    return GestureDetector(
      onTap: () => onSelect(value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.borderColor(context).withOpacity(0.15) : AppTheme.bg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.borderColor(context) : Colors.grey[800]!,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              groupValue: groupValue,
              activeColor: AppTheme.borderColor(context),
              onChanged: (val) {
                if (val != null) onSelect(val);
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(desc, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleDisable(Map staff) async {
    final String currentStatus = (staff['status'] ?? 'active').toString().toLowerCase();
    final String nextStatus = currentStatus == 'disabled' ? 'active' : 'disabled';
    final String actionText = nextStatus == 'disabled' ? 'disable' : 'enable';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text('${actionText.toUpperCase()} Staff Member?', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to $actionText "${staff['name']}"?\n'
          '${nextStatus == 'disabled' ? 'Disabled staff members are blocked at login.' : 'This will reactivate their account.'}',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: nextStatus == 'disabled' ? Theme.of(context).colorScheme.error : AppTheme.borderColor(context), foregroundColor: AppTheme.onAccent(context)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(nextStatus == 'disabled' ? 'Disable' : 'Enable'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'manage-staff',
        body: {
          'action': 'set_status',
          'staffId': staff['id'],
          'status': nextStatus,
        },
      );

      final data = response.data;
      if (response.status == 200 && (data is Map && data['ok'] == true)) {
        if (!mounted) return;
        TopToast.show(context, 'Staff status set to $nextStatus', type: ToastType.success);
        _loadStaff();
      } else {
        final err = (data is Map && data['error'] != null) ? data['error'].toString() : 'Failed to update status';
        if (!mounted) return;
        TopToast.show(context, err, type: ToastType.error);
      }
    } catch (e) {
      final msg = _parseFunctionError(e);
      if (!mounted) return;
      TopToast.show(context, msg, type: ToastType.error);
    }
  }

  Future<void> _deleteStaff(Map staff) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text('DELETE Staff Member?', style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to permanently delete "${staff['name']}"?\nThis will delete their user record and login account.',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'manage-staff',
        body: {
          'action': 'delete',
          'staffId': staff['id'],
        },
      );

      final data = response.data;
      if (response.status == 200 && (data is Map && data['ok'] == true)) {
        if (!mounted) return;
        TopToast.show(context, 'Staff member deleted successfully', type: ToastType.success);
        _loadStaff();
      } else {
        final err = (data is Map && data['error'] != null) ? data['error'].toString() : 'Failed to delete staff member';
        if (!mounted) return;
        TopToast.show(context, err, type: ToastType.error);
      }
    } catch (e) {
      final msg = _parseFunctionError(e);
      if (!mounted) return;
      TopToast.show(context, msg, type: ToastType.error);
    }
  }

  String _formatRoleLabel(String? role) {
    final r = (role ?? '').toLowerCase().trim();
    if (r == 'owner' || r == 'admin') return 'Owner';
    if (r == 'manager') return 'Manager';
    if (r == 'support_lead' || r == 'support agent' || r == 'support lead') return 'Support Lead';
    if (r == 'staff') return 'Staff';
    return role?.toUpperCase() ?? 'Staff';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final currentUserEmail = (auth.user?['email'] ?? '').toString().toLowerCase();
    final currentUserRole = (auth.user?['role'] ?? '').toString().toLowerCase();
    final bool isOwnerViewer = currentUserRole == 'owner' || currentUserRole == 'admin' || currentUserEmail == 'admin@urbannest.com';

    // Filter staff list
    final filteredStaff = staffList.where((s) {
      final name = (s['name'] ?? '').toString().toLowerCase();
      final email = (s['email'] ?? '').toString().toLowerCase();
      final q = _searchQuery.trim().toLowerCase();
      if (q.isNotEmpty && !name.contains(q) && !email.contains(q)) {
        return false;
      }

      final roleCode = (s['role'] ?? '').toString().trim().toLowerCase();
      final status = (s['status'] ?? 'active').toString().trim().toLowerCase();

      if (_selectedFilter == 'Manager') return roleCode == 'manager';
      if (_selectedFilter == 'Support Lead') return roleCode == 'support_lead' || roleCode == 'support lead';
      if (_selectedFilter == 'Staff') return roleCode == 'staff';
      if (_selectedFilter == 'Disabled') return status == 'disabled';

      return true;
    }).toList();

    // Grouping
    final Map<String, List> groups = {
      'Owner': [],
      'Manager': [],
      'Support Lead': [],
      'Staff': [],
    };

    for (var s in filteredStaff) {
      final roleCode = (s['role'] ?? '').toString().trim().toLowerCase();
      final email = (s['email'] ?? '').toString().toLowerCase();
      if (roleCode == 'owner' || roleCode == 'admin' || email == 'admin@urbannest.com') {
        groups['Owner']!.add(s);
      } else if (roleCode == 'manager') {
        groups['Manager']!.add(s);
      } else if (roleCode == 'support_lead' || roleCode == 'support lead') {
        groups['Support Lead']!.add(s);
      } else {
        groups['Staff']!.add(s);
      }
    }

    final filters = ['All', 'Manager', 'Support Lead', 'Staff', 'Disabled'];

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text('Staff & Roles Management', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
        actions: [
          if (isOwnerViewer)
            IconButton(
              icon: Icon(Icons.person_add, color: AppTheme.borderColor(context)),
              tooltip: 'Add Staff',
              onPressed: _navigateToAddStaff,
            ),
        ],
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : RefreshIndicator(
              color: AppTheme.borderColor(context),
              backgroundColor: AppTheme.card(context),
              onRefresh: _loadStaff,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  // Search Bar
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search staff by name or email...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                      filled: true,
                      fillColor: AppTheme.card(context),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: filters.map((f) {
                        final isSel = f == _selectedFilter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(f, style: TextStyle(color: isSel ? Colors.black : Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                            selected: isSel,
                            selectedColor: AppTheme.borderColor(context),
                            backgroundColor: AppTheme.card(context),
                            onSelected: (_) => setState(() => _selectedFilter = f),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (filteredStaff.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text('No staff members found.', style: TextStyle(color: Colors.grey, fontSize: 14)),
                      ),
                    )
                  else
                    ...['Owner', 'Manager', 'Support Lead', 'Staff'].expand((groupKey) {
                      final items = groups[groupKey]!;
                      if (items.isEmpty) return <Widget>[];

                      return [
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 8),
                          child: Text(
                            '$groupKey (${items.length})',
                            style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                        ...items.map((s) {
                          final name = s['name'] ?? 'Staff Member';
                          final email = s['email'] ?? '';
                          final roleStr = (s['role'] ?? '').toString().toLowerCase();
                          final isTargetOwner = groupKey == 'Owner' || roleStr == 'owner' || roleStr == 'admin' || email.toLowerCase() == 'admin@urbannest.com';
                          final isSelf = email.toLowerCase() == currentUserEmail;
                          final isDisabled = (s['status'] ?? 'active').toString().toLowerCase() == 'disabled';

                          final bool canManageRow = isOwnerViewer && !isTargetOwner;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.card(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDisabled ? Colors.redAccent.withOpacity(0.4) : AppTheme.borderColor(context).withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: isDisabled ? Colors.grey[700] : AppTheme.borderColor(context),
                                  child: Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : 'S',
                                    style: TextStyle(color: isDisabled ? Colors.white : Colors.black, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              name,
                                              style: TextStyle(
                                                color: isDisabled ? Colors.grey[400] : Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                decoration: isDisabled ? TextDecoration.lineThrough : null,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (isSelf) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(color: AppTheme.borderColor(context), borderRadius: BorderRadius.circular(4)),
                                              child: Text('YOU', style: TextStyle(color: AppTheme.onAccent(context), fontSize: 9, fontWeight: FontWeight.bold)),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        email,
                                        style: TextStyle(color: Colors.grey[400], fontSize: 11),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.borderColor(context).withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: AppTheme.borderColor(context), width: 0.8),
                                      ),
                                      child: Text(_formatRoleLabel(s['role']), style: TextStyle(color: AppTheme.borderColor(context), fontSize: 10, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: isDisabled ? Colors.redAccent.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isDisabled ? 'Disabled' : 'Active',
                                        style: TextStyle(color: isDisabled ? Colors.redAccent : Colors.green, fontSize: 9, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                                if (canManageRow) ...[
                                  IconButton(
                                    icon: Icon(Icons.edit_outlined, color: AppTheme.borderColor(context), size: 18),
                                    tooltip: 'Edit Role',
                                    onPressed: () => _showEditRoleSheet(s),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      isDisabled ? Icons.check_circle_outline : Icons.block,
                                      color: isDisabled ? Colors.green : Colors.orangeAccent,
                                      size: 18,
                                    ),
                                    tooltip: isDisabled ? 'Enable Account' : 'Disable Account',
                                    onPressed: () => _toggleDisable(s),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error, size: 18),
                                    tooltip: 'Delete Account',
                                    onPressed: () => _deleteStaff(s),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                      ];
                    }),
                ],
              ),
            ),
    );
  }
}

class AddStaffScreen extends StatefulWidget {
  final VoidCallback onSave;
  const AddStaffScreen({super.key, required this.onSave});

  @override
  State<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends State<AddStaffScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  String _role = 'Manager';
  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _createStaff() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();

    if (name.isEmpty) {
      TopToast.show(context, 'Please enter staff name', type: ToastType.warning);
      return;
    }

    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      TopToast.show(context, 'Please enter a valid email address', type: ToastType.warning);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final roleValue = _role == 'Support Lead' ? 'support_lead' : _role.toLowerCase();

      final response = await Supabase.instance.client.functions.invoke(
        'manage-staff',
        body: {
          'action': 'create',
          'name': name,
          'email': email,
          'role': roleValue,
        },
      );

      final data = response.data;
      if (response.status == 200 && (data is Map && data['ok'] == true)) {
        widget.onSave();
        if (!mounted) return;
        Navigator.pop(context);
        TopToast.show(
          context,
          'Invitation sent to $email.',
          type: ToastType.success,
        );
      } else {
        final err = (data is Map && data['error'] != null) ? data['error'].toString() : 'Failed to create staff member';
        if (!mounted) return;
        TopToast.show(context, err, type: ToastType.error);
      }
    } catch (e) {
      final msg = _parseFunctionError(e);
      if (!mounted) return;
      TopToast.show(context, msg, type: ToastType.error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text('Invite / Add Staff Member', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Staff Details & Role Assignment', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Staff Name *',
                labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Email Address *',
                labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _role,
              dropdownColor: AppTheme.card(context),
              decoration: InputDecoration(
                labelText: 'Role Permission *',
                labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: ['Manager', 'Support Lead', 'Staff']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(color: Colors.white))))
                  .toList(),
              onChanged: (val) => setState(() => _role = val ?? 'Staff'),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.card(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.borderColor(context), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Staff members will receive an email link to set their own password securely upon invitation.',
                      style: TextStyle(color: Colors.grey[400], fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.borderColor(context),
                  foregroundColor: AppTheme.onAccent(context),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isLoading ? null : _createStaff,
                child: _isLoading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                    : const Text('Create & Invite Staff Member', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Dedicated Screen for a Specific Category's Products
class AdminCategoryProductsScreen extends StatefulWidget {
  final Map category;
  final List categories;
  final VoidCallback onUpdate;

  const AdminCategoryProductsScreen({
    super.key,
    required this.category,
    required this.categories,
    required this.onUpdate,
  });

  @override
  State<AdminCategoryProductsScreen> createState() => _AdminCategoryProductsScreenState();
}

class _AdminCategoryProductsScreenState extends State<AdminCategoryProductsScreen> {
  late Map currentCategory;
  List products = [];
  bool loading = true;
  final _client = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    currentCategory = Map.from(widget.category);
    _fetchCategoryProducts();
  }

  Future<void> _fetchCategoryProducts() async {
    setState(() => loading = true);
    try {
      final rawId = currentCategory['id'];
      final catId = (rawId is num) ? rawId.toInt() : (int.tryParse(rawId?.toString() ?? '') ?? 0);
      final query = _client.from('products').select('*, categories(name)').neq('status', 'deleted');
      
      dynamic pRes;
      if (rawId == 'gifts' || rawId == -1) {
        pRes = await query.eq('is_reward_gift', true).order('created_at', ascending: false);
      } else if (catId == 0) {
        pRes = await query.order('created_at', ascending: false);
      } else {
        pRes = await query.eq('category_id', catId).order('created_at', ascending: false);
      }

      if (pRes is List) {
        products = pRes;
      } else {
        products = [];
      }
    } catch (e) {
      debugPrint('Fetch category products error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _showEditCategoryModal() {
    final editNameCtrl = TextEditingController(text: currentCategory['name'] ?? '');
    String editIconKey = currentCategory['icon']?.toString() ?? 'category';

    final List<Map<String, dynamic>> availableIcons = [
      {'name': 'Chairs', 'icon': Icons.chair, 'key': 'chair'},
      {'name': 'Tables', 'icon': Icons.table_restaurant, 'key': 'table_restaurant'},
      {'name': 'Sofas & Armchairs', 'icon': Icons.weekend, 'key': 'weekend'},
      {'name': 'Beds & Storage', 'icon': Icons.bed, 'key': 'bed'},
      {'name': 'Wardrobes', 'icon': Icons.door_sliding, 'key': 'wardrobe'},
      {'name': 'Cabinets', 'icon': Icons.kitchen, 'key': 'cabinet'},
      {'name': 'Desks & Office', 'icon': Icons.desk, 'key': 'desk'},
      {'name': 'Bookshelves', 'icon': Icons.menu_book, 'key': 'bookshelf'},
      {'name': 'TV Stands', 'icon': Icons.tv, 'key': 'tv_stand'},
      {'name': 'Outdoor Furniture', 'icon': Icons.deck, 'key': 'deck'},
      {'name': 'Lamps & Lighting', 'icon': Icons.lightbulb_outline, 'key': 'lightbulb_outline'},
      {'name': 'Pendant / Ceiling Lights', 'icon': Icons.light, 'key': 'light'},
      {'name': 'Home Decor', 'icon': Icons.local_florist, 'key': 'local_florist'},
      {'name': 'Curtains & Drapes', 'icon': Icons.curtains, 'key': 'curtains'},
      {'name': 'Kitchenware', 'icon': Icons.flatware, 'key': 'flatware'},
      {'name': 'Bathroom', 'icon': Icons.bathtub, 'key': 'bathtub'},
      {'name': 'General / Other', 'icon': Icons.category, 'key': 'category'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (ctx, setEditState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rename / Edit Category',
                          style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 17),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey, size: 20),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: editNameCtrl,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: 'Category Name',
                        labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                        filled: true,
                        fillColor: Colors.black38,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Category Icon:', style: TextStyle(color: Colors.white, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: availableIcons.any((ic) => ic['key'] == editIconKey) ? editIconKey : 'category',
                      dropdownColor: AppTheme.card(context),
                      borderRadius: BorderRadius.circular(12),
                      icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.borderColor(context)),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.black38,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: availableIcons.map((ic) {
                        return DropdownMenuItem<String>(
                          value: ic['key'],
                          child: Row(
                            children: [
                              Icon(ic['icon'], color: AppTheme.borderColor(context), size: 20),
                              const SizedBox(width: 10),
                              Text(ic['name'], style: const TextStyle(color: Colors.white, fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setEditState(() => editIconKey = val);
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.borderColor(context),
                          foregroundColor: AppTheme.onAccent(context),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final newName = editNameCtrl.text.trim();
                          if (newName.isEmpty) return;
                          try {
                            try {
                              await _client.from('categories').update({
                                'name': newName,
                                'icon': editIconKey,
                              }).eq('id', currentCategory['id']);
                            } catch (_) {
                              await _client.from('categories').update({
                                'name': newName,
                              }).eq('id', currentCategory['id']);
                            }

                            setState(() {
                              currentCategory['name'] = newName;
                              currentCategory['icon'] = editIconKey;
                            });

                            widget.onUpdate();
                            if (!mounted) return;
                            Navigator.pop(modalCtx);
                            TopToast.show(context, 'Category updated successfully!', type: ToastType.success);
                          } catch (e) {
                            TopToast.show(context, 'Failed to update category: $e', type: ToastType.error);
                          }
                        },
                        child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddProductForThisCat() {
    if (!_requirePermission(context, 'products.edit')) return;
    final categoryId = currentCategory['id'];
    final isGiftCategory = categoryId == 'gifts' || categoryId == -1;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminProductFormScreen(
          product: {
            if (!isGiftCategory) 'category_id': categoryId,
            if (isGiftCategory) 'is_reward_gift': true,
          },
          categories: widget.categories,
          onSave: () {
            _fetchCategoryProducts();
            widget.onUpdate();
          },
        ),
      ),
    );
  }

  void _showEditProduct(Map product) {
    if (!_requirePermission(context, 'products.edit')) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminProductFormScreen(
          product: product,
          categories: widget.categories,
          onSave: () {
            _fetchCategoryProducts();
            widget.onUpdate();
          },
        ),
      ),
    );
  }

  void _deleteProduct(int id) async {
    if (!_requirePermission(context, 'products.edit')) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text('Delete Product', style: TextStyle(color: AppTheme.borderColor(context))),
        content: const Text('Are you sure you want to delete this product?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      products.removeWhere((item) => item['id']?.toString() == id.toString());
    });

    try {
      try {
        await _client.from('cart').delete().eq('product_id', id);
        await _client.from('wishlist').delete().eq('product_id', id);
        await _client.from('product_reviews').delete().eq('product_id', id);
        await _client.from('order_items').update({'product_id': null}).eq('product_id', id);
      } catch (e) {
        debugPrint('Cleanup dependent references error: $e');
      }

      bool success = false;
      try {
        final res = await _client.from('products').delete().eq('id', id).select();
        if (res is List && res.isNotEmpty) success = true;
      } catch (e) {
        debugPrint('Hard delete products error: $e');
      }

      if (!success) {
        try {
          await _client.from('products').update({'status': 'deleted'}).eq('id', id);
        } catch (_) {}
      }

      await _fetchCategoryProducts();
      widget.onUpdate();
      if (mounted) TopToast.show(context, 'Product deleted successfully!', type: ToastType.success);
    } catch (e) {
      await _fetchCategoryProducts();
      if (mounted) TopToast.show(context, 'Failed to delete product', type: ToastType.error);
    }
  }

  Future<void> _updateStock(Map p, int delta) async {
    final currentStock = (p['stock'] as num?)?.toInt() ?? 0;
    final newStock = currentStock + delta;
    if (newStock < 0) return;
    try {
      await _client.from('products').update({'stock': newStock}).eq('id', p['id']);
      setState(() {
        p['stock'] = newStock;
      });
      TopToast.show(context, 'Stock updated to $newStock', type: ToastType.success);
      widget.onUpdate();
    } catch (e) {
      TopToast.show(context, 'Failed to update stock', type: ToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catName = currentCategory['name'] ?? 'Category';

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Icon(getCategoryIcon(currentCategory), color: AppTheme.borderColor(context), size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                catName,
                style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.edit, color: AppTheme.borderColor(context)),
            tooltip: 'Rename / Edit Category',
            onPressed: _showEditCategoryModal,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Category Top Banner Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFF2D4A43),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
                boxShadow: [
                  BoxShadow(color: AppTheme.borderColor(context).withOpacity(0.15), blurRadius: 10, spreadRadius: 1),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.card(context),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                    ),
                    child: Icon(getCategoryIcon(currentCategory), color: AppTheme.borderColor(context), size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          catName,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${products.length} products listed',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.borderColor(context),
                      foregroundColor: AppTheme.onAccent(context),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _showAddProductForThisCat,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Products List
            Expanded(
              child: loading
                  ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                  : products.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(getCategoryIcon(currentCategory), size: 54, color: Colors.grey[600]),
                              const SizedBox(height: 12),
                              Text('No products in "$catName" yet', style: TextStyle(color: Colors.grey[400], fontSize: 15)),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.borderColor(context),
                                  foregroundColor: AppTheme.onAccent(context),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                                onPressed: _showAddProductForThisCat,
                                icon: const Icon(Icons.add, size: 18),
                                label: Text('Add First Product to $catName', style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: products.length,
                          itemBuilder: (_, i) {
                            final p = products[i];
                            final bool isGiftItem = p['is_reward_gift'] == true;
                            final int giftRank = (p['gift_tier_rank'] as num?)?.toInt() ?? 1;
                            final String tierName = giftRank == 4 ? 'Urban Master' : (giftRank == 3 ? 'Urban Pioneer' : (giftRank == 2 ? 'Urban Explorer' : 'Urban Seeker'));

                            return Card(
                              color: AppTheme.card(context),
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            p['image'] ?? '',
                                            width: 50,
                                            height: 50,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Icon(Icons.inventory_2, color: AppTheme.borderColor(context)),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p['name'] ?? '',
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              if (isGiftItem) ...[
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  margin: const EdgeInsets.only(bottom: 4),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.borderColor(context).withOpacity(0.2),
                                                    borderRadius: BorderRadius.circular(6),
                                                    border: Border.all(color: AppTheme.borderColor(context), width: 0.8),
                                                  ),
                                                  child: Text(
                                                    'GIFT - $tierName',
                                                    style: TextStyle(color: AppTheme.borderColor(context), fontSize: 10, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                                Text(
                                                  'Worth RM ${p['price']} • Stock: ${p['stock']}',
                                                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ] else ...[
                                                Text(
                                                  'RM ${p['price']} • Stock: ${p['stock']}',
                                                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Divider(color: Colors.white24, height: 1),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Wrap(
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          spacing: 4,
                                          children: [
                                            InkWell(
                                              onTap: () => _updateStock(p, -1),
                                              child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.remove_circle_outline, color: Colors.orange, size: 18)),
                                            ),
                                            Text(
                                              '${p['stock'] ?? 0}',
                                              style: TextStyle(
                                                color: ((p['stock'] as num?)?.toInt() ?? 0) <= 0 ? Colors.redAccent : Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () => _updateStock(p, 1),
                                              child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.add_circle_outline, color: Colors.greenAccent, size: 18)),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              constraints: const BoxConstraints(),
                                              padding: const EdgeInsets.all(6),
                                              icon: Icon(Icons.edit, color: AppTheme.borderColor(context), size: 18),
                                              tooltip: 'Edit Product',
                                              onPressed: () => _showEditProduct(p),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              constraints: const BoxConstraints(),
                                              padding: const EdgeInsets.all(6),
                                              icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error, size: 18),
                                              tooltip: 'Delete Product',
                                              onPressed: () => _deleteProduct(p['id']),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// FULL PAGE REPORTS & ANALYTICS SCREEN WITH REAL DATA & CATEGORIES BREAKDOWN
// ============================================================================
class AdminReportsScreen extends StatefulWidget {
  final Map? stats;
  final List orders;

  const AdminReportsScreen({super.key, this.stats, required this.orders});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  String selectedFilter = '30D'; // 7D, 30D, 90D, All
  bool loading = true;
  List _orders = [];
  List orderItems = [];
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _orders = List.from(widget.orders);
    _loadOrderItems();
  }

  Future<void> _loadOrderItems() async {
    try {
      final client = Supabase.instance.client;
      final rpcDash = await client.rpc('get_staff_dashboard_data');
      if (rpcDash is! Map || rpcDash['success'] != true) {
        final message = rpcDash is Map ? rpcDash['message'] : null;
        throw StateError(message?.toString() ?? 'Dashboard report RPC returned no data.');
      }

      final rpcOrders = (rpcDash['orders'] as List?) ?? [];
      final rpcItems = (rpcDash['order_items'] as List?) ?? [];
      if (mounted) {
        setState(() {
          _orders = List.from(rpcOrders);
          orderItems = List.from(rpcItems);
          _loadError = null;
          loading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load complete manager report data: $e');
      if (mounted) {
        setState(() {
          _loadError = 'Could not load complete report data. Apply the Manager Reports migration in Supabase and confirm this account is an active Manager.';
          loading = false;
        });
      }
    }
  }

  List getFilteredOrders() {
    final now = DateTime.now();
    return _orders.where((o) {
      final createdAtStr = o['created_at']?.toString();
      if (createdAtStr == null) return true;
      final dt = DateTime.tryParse(createdAtStr)?.toLocal() ?? now;
      final diff = now.difference(dt).inDays;
      if (selectedFilter == '7D') return diff <= 7;
      if (selectedFilter == '30D') return diff <= 30;
      if (selectedFilter == '90D') return diff <= 90;
      return true; // All
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final allFilteredOrders = getFilteredOrders();

    final validOrders = allFilteredOrders.where((o) {
      final st = (o['status'] ?? '').toString().toLowerCase();
      final pst = (o['payment_status'] ?? '').toString().toLowerCase();
      return st != 'cancelled' && pst != 'refunded';
    }).toList();

    final cancelledOrders = allFilteredOrders.where((o) {
      final st = (o['status'] ?? '').toString().toLowerCase();
      final pst = (o['payment_status'] ?? '').toString().toLowerCase();
      return st == 'cancelled' || pst == 'refunded';
    }).toList();

    double netSales = 0.0;
    for (var o in validOrders) {
      netSales += (o['total_amount'] as num?)?.toDouble() ?? 0.0;
    }

    double cancelledSales = 0.0;
    for (var o in cancelledOrders) {
      cancelledSales += (o['total_amount'] as num?)?.toDouble() ?? 0.0;
    }

    final int totalValidOrders = validOrders.length;
    final int totalCancelledOrders = cancelledOrders.length;
    final String avgOrder = totalValidOrders > 0 ? (netSales / totalValidOrders).toStringAsFixed(2) : '0.00';

    // Calculate category sales based on VALID filtered orders and orderItems
    final validOrderIds = validOrders.map((o) => o['id']).toSet();
    Map<String, double> catSalesMap = {};
    double totalCategorySales = 0;

    for (var item in orderItems) {
      if (validOrderIds.contains(item['order_id'])) {
        final prod = item['products'];
        String catName = 'General';
        if (prod != null) {
          final catObj = prod['categories'];
          if (catObj != null && catObj['name'] != null) {
            catName = catObj['name'].toString();
          }
        }
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
        final amount = qty * price;
        catSalesMap[catName] = (catSalesMap[catName] ?? 0.0) + amount;
        totalCategorySales += amount;
      }
    }

    // Sort categories by sales descending
    final sortedCategories = catSalesMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Reports & Analytics', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_outlined, color: AppTheme.borderColor(context), size: 42),
                        const SizedBox(height: 12),
                        Text(
                          _loadError!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.text(context)),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () {
                            setState(() => loading = true);
                            _loadOrderItems();
                          },
                          child: Text('Retry', style: TextStyle(color: AppTheme.borderColor(context))),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Filter Pills (7D, 30D, 90D, All)
                  Row(
                    children: ['7D', '30D', '90D', 'All'].map((filter) {
                      final isSel = selectedFilter == filter;
                      return GestureDetector(
                        onTap: () => setState(() => selectedFilter = filter),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel ? AppTheme.borderColor(context) : AppTheme.card(context),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              color: isSel ? Colors.black : Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Metrics Cards Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.4,
                    children: [
                      _metricTile('Net Sales', 'RM ${netSales.toStringAsFixed(2)}', Icons.attach_money, 'Excludes cancelled'),
                      _metricTile('Total Orders', '$totalValidOrders', Icons.shopping_bag_outlined, 'Valid orders'),
                      _metricTile('Avg Order Value', 'RM $avgOrder', Icons.analytics_outlined, 'Per valid transaction'),
                      _metricTile('Cancelled', '$totalCancelledOrders orders', Icons.cancel_outlined, 'RM ${cancelledSales.toStringAsFixed(2)} cancelled', isAlert: true),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Sales Trend Line Chart Section
                  const Text('Sales Performance Trend', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Net revenue overview for past $selectedFilter (excluding cancelled)', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.card(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Net Sales Trend (RM)', style: TextStyle(color: Colors.grey[300], fontSize: 13, fontWeight: FontWeight.bold)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Color(0xFF4CAF50).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('Live Data', style: TextStyle(color: Color(0xFF4CAF50), fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 180,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: SalesLineChartPainter(orders: validOrders, lineColor: AppTheme.borderColor(context)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Top Categories Sales Breakdown
                  const Text('Top Categories Sales', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Sales breakdown by member purchases', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                  const SizedBox(height: 14),

                  if (sortedCategories.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: Text('No category sales data for this period', style: TextStyle(color: Colors.grey))),
                    )
                  else
                    ...sortedCategories.map((entry) {
                      final catName = entry.key;
                      final amount = entry.value;
                      final ratio = totalCategorySales > 0 ? (amount / totalCategorySales) : 0.0;
                      return _categorySalesTile(
                        catName,
                        'RM ${amount.toStringAsFixed(2)}',
                        ratio,
                        _getCategoryIcon(catName),
                      );
                    }),
                ],
              ),
            ),
    );
  }

  Widget _metricTile(String title, String value, IconData icon, String subtitle, {bool isAlert = false}) {
    final accentColor = isAlert ? Color(0xFFE53935) : AppTheme.borderColor(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: accentColor, size: 20),
              Icon(isAlert ? Icons.arrow_downward : Icons.north_east, color: isAlert ? Color(0xFFE53935) : Color(0xFF4CAF50), size: 14),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: isAlert ? Color(0xFFEF5350) : Colors.white, fontSize: 13, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 11)),
        ],
      ),
    );
  }

  Widget _categorySalesTile(String title, String amount, double ratio, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.borderColor(context).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppTheme.borderColor(context), size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text('${(ratio * 100).toInt()}% of total sales', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                  ],
                ),
              ),
              Text(amount, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: Colors.white10,
              color: AppTheme.borderColor(context),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('living') || lower.contains('sofa')) return Icons.chair;
    if (lower.contains('office') || lower.contains('desk')) return Icons.desk;
    if (lower.contains('bed') || lower.contains('storage')) return Icons.bed;
    if (lower.contains('lamp') || lower.contains('light')) return Icons.lightbulb_outline;
    if (lower.contains('outdoor') || lower.contains('garden')) return Icons.deck;
    if (lower.contains('tv') || lower.contains('entertainment')) return Icons.tv;
    return Icons.category;
  }
}

// CustomPainter Line Chart for Sales Trend
class SalesLineChartPainter extends CustomPainter {
  final List orders;
  final Color lineColor;
  SalesLineChartPainter({required this.orders, this.lineColor = const Color(0xFFD4AF37)});

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    final dotOutlinePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    if (orders.isEmpty) {
      final path = Path()
        ..moveTo(0, size.height * 0.9)
        ..lineTo(size.width, size.height * 0.9);
      canvas.drawPath(path, linePaint);
      return;
    }

    final sorted = List.from(orders)..sort((a, b) {
      final da = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime(2023);
      final db = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime(2023);
      return da.compareTo(db);
    });

    List<double> amounts = [];
    if (sorted.length <= 6) {
      amounts = sorted.map((o) => (o['total_amount'] as num?)?.toDouble() ?? 0.0).toList();
      while (amounts.length < 6) {
        amounts.insert(0, amounts.first);
      }
    } else {
      int chunkSize = (sorted.length / 6).ceil();
      for (int i = 0; i < 6; i++) {
        double chunkSum = 0;
        int count = 0;
        for (int j = i * chunkSize; j < (i + 1) * chunkSize && j < sorted.length; j++) {
          chunkSum += (sorted[j]['total_amount'] as num?)?.toDouble() ?? 0.0;
          count++;
        }
        amounts.add(count > 0 ? chunkSum / count : 0.0);
      }
    }

    double maxVal = amounts.reduce((a, b) => a > b ? a : b);
    if (maxVal <= 0) maxVal = 100.0;

    List<Offset> points = [];
    for (int i = 0; i < amounts.length; i++) {
      double x = (i / (amounts.length - 1)) * size.width;
      double y = size.height - (amounts[i] / maxVal) * (size.height * 0.8) - 10;
      points.add(Offset(x, y));
    }

    final path = Path();
    if (points.isNotEmpty) {
      path.moveTo(points.first.dx, points.first.dy);
      for (int i = 0; i < points.length - 1; i++) {
        final p1 = points[i];
        final p2 = points[i+1];
        final ctrl1 = Offset((p1.dx + p2.dx) / 2, p1.dy);
        final ctrl2 = Offset((p1.dx + p2.dx) / 2, p2.dy);
        path.cubicTo(ctrl1.dx, ctrl1.dy, ctrl2.dx, ctrl2.dy, p2.dx, p2.dy);
      }
    }

    canvas.drawPath(path, linePaint);

    for (var pt in points) {
      canvas.drawCircle(pt, 5, dotOutlinePaint);
      canvas.drawCircle(pt, 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

// ============================================================================
// FULL PAGE REGISTERED MEMBERS SCREEN WITH SEARCH & DIRECT CHAT
// ============================================================================
class AdminMembersScreen extends StatefulWidget {
  final List? members;
  final VoidCallback? onUpdate;

  const AdminMembersScreen({
    super.key,
    this.members,
    this.onUpdate,
  });

  @override
  State<AdminMembersScreen> createState() => _AdminMembersScreenState();
}

class _AdminMembersScreenState extends State<AdminMembersScreen> with WidgetsBindingObserver {
  List membersList = [];
  bool loading = true;
  bool loadingMore = false;
  bool hasMore = true;
  int totalCount = 0;
  final int pageSize = 100;
  int currentOffset = 0;

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  Timer? _searchDebounce;
  final ScrollController _scrollController = ScrollController();
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
    if (widget.members != null && widget.members!.isNotEmpty) {
      membersList = List.from(widget.members!);
      totalCount = membersList.length;
      loading = false;
    }
    _loadMembers(reset: true);
    _subscribeRealtime();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchCtrl.dispose();
    if (_realtimeChannel != null) {
      Supabase.instance.client.removeChannel(_realtimeChannel!);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadMembers(reset: true);
    }
  }

  void _subscribeRealtime() {
    try {
      _realtimeChannel = Supabase.instance.client
          .channel('members-live')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'users',
            callback: (payload) {
              debugPrint('Members Realtime event: ${payload.eventType}, newRecord: ${payload.newRecord}');
              _loadMembers(reset: true);
            },
          )
          .subscribe();
    } catch (e) {
      debugPrint('Realtime member subscribe error: $e');
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!loading && !loadingMore && hasMore) {
        _loadMembers(reset: false);
      }
    }
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _searchQuery = val.trim();
        });
        _loadMembers(reset: true);
      }
    });
  }

  Future<void> _loadMembers({bool reset = false}) async {
    if (reset) {
      currentOffset = 0;
      hasMore = true;
      if (membersList.isEmpty) {
        setState(() => loading = true);
      }
    } else {
      if (loadingMore || !hasMore) return;
      setState(() => loadingMore = true);
    }

    try {
      final client = Supabase.instance.client;
      final q = _searchQuery.trim().toLowerCase();

      List rows = [];
      int finalCount = 0;

      // Try RPC first as it is authoritative for staff/manager member management
      try {
        final rpcDash = await client.rpc('get_staff_dashboard_data');
        if (rpcDash is Map && rpcDash['success'] == true) {
          final rpcMembers = (rpcDash['members'] as List?) ?? [];
          final filteredRpc = rpcMembers.where((m) {
            final r = (m['role'] ?? '').toString().toLowerCase().trim();
            if (['admin', 'owner', 'manager', 'support_lead', 'staff'].contains(r)) return false;
            if (q.isEmpty) return true;
            final name = (m['name'] ?? '').toString().toLowerCase();
            final email = (m['email'] ?? '').toString().toLowerCase();
            return name.contains(q) || email.contains(q);
          }).toList();
          finalCount = filteredRpc.length;
          if (currentOffset < filteredRpc.length) {
            final end = (currentOffset + pageSize).clamp(0, filteredRpc.length);
            rows = filteredRpc.sublist(currentOffset, end);
          }
        }
      } catch (_) {}

      // Fallback to table query if RPC returned empty
      if (rows.isEmpty && finalCount == 0) {
        final res = await client.from('users').select('*').order('created_at', ascending: false);
        if (res is List) {
          final filteredUsers = res.where((m) {
            final r = (m['role'] ?? '').toString().toLowerCase().trim();
            if (['admin', 'owner', 'manager', 'support_lead', 'staff'].contains(r)) return false;
            if (q.isEmpty) return true;
            final name = (m['name'] ?? '').toString().toLowerCase();
            final email = (m['email'] ?? '').toString().toLowerCase();
            return name.contains(q) || email.contains(q);
          }).toList();
          finalCount = filteredUsers.length;
          if (currentOffset < filteredUsers.length) {
            final end = (currentOffset + pageSize).clamp(0, filteredUsers.length);
            rows = filteredUsers.sublist(currentOffset, end);
          }
        }
      }

      if (mounted) {
        setState(() {
          totalCount = finalCount;
          if (reset) {
            membersList = List.from(rows);
          } else {
            membersList.addAll(rows);
          }
          currentOffset = membersList.length;
          hasMore = rows.length >= pageSize && membersList.length < totalCount;
          loading = false;
          loadingMore = false;
        });
      }
      widget.onUpdate?.call();
    } catch (e) {
      debugPrint('Load members error: $e');
      if (mounted) {
        setState(() {
          loading = false;
          loadingMore = false;
        });
        TopToast.show(context, 'Failed to load members: $e', type: ToastType.error);
      }
    }
  }

  bool _isNewMember(dynamic createdAt) {
    if (createdAt == null) return false;
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      final diff = DateTime.now().difference(dt);
      return diff.inDays <= 7 && !diff.isNegative;
    } catch (_) {
      return false;
    }
  }

  String _formatJoinedDate(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return 'Joined ${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return '';
    }
  }

  Color _getStatusColor(String? status) {
    if (status == null) return Colors.grey;
    final s = status.toLowerCase();
    if (s == 'active' || s == 'delivered' || s == 'confirmed' || s == 'success') {
      return Color(0xFF4CAF50);
    } else if (s == 'suspended' || s == 'inactive' || s == 'cancelled' || s == 'rejected') {
      return Color(0xFFE53935);
    }
    return AppTheme.borderColor(context);
  }

  void _showMemberActionDialog(Map member) {
    final currentStatus = (member['status'] ?? 'active').toString().toLowerCase();
    final isSuspended = currentStatus == 'suspended' || currentStatus == 'disabled';
    final actionText = isSuspended ? 'Unsuspend' : 'Suspend';
    final targetStatus = isSuspended ? 'active' : 'suspended';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text('$actionText Member Account', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Member: ${member['name'] ?? 'Member'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Text('Email: ${member['email']}', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            Text('Current Status: ${currentStatus.toUpperCase()}', style: TextStyle(color: _getStatusColor(currentStatus), fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(
              'Are you sure you want to $actionText this member account?',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isSuspended ? Color(0xFF4CAF50) : Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
            ),
            icon: Icon(isSuspended ? Icons.check_circle_outline : Icons.block, size: 18),
            label: Text('$actionText Account'),
            onPressed: () async {
              try {
                await Supabase.instance.client
                    .from('users')
                    .update({'status': targetStatus})
                    .eq('id', member['id']);
                member['status'] = targetStatus;
                if (!mounted) return;
                Navigator.pop(ctx);
                TopToast.show(context, 'Member account ${isSuspended ? 'unsuspended' : 'suspended'} successfully', type: ToastType.success);
                _loadMembers(reset: true);
                widget.onUpdate?.call();
              } catch (e) {
                TopToast.show(context, 'Failed to update member status: $e', type: ToastType.error);
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Registered Members ($totalCount)', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search members by name or email...',
                  hintStyle: TextStyle(color: Colors.grey[500]),
                  prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppTheme.card(context),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Members List
            Expanded(
              child: loading && membersList.isEmpty
                  ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                  : membersList.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline_rounded, size: 54, color: Colors.grey[600]),
                              const SizedBox(height: 12),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? "No results for '$_searchQuery'"
                                    : "No members yet",
                                style: TextStyle(color: Colors.grey[400], fontSize: 15, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          color: AppTheme.borderColor(context),
                          backgroundColor: AppTheme.card(context),
                          onRefresh: () => _loadMembers(reset: true),
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: membersList.length + (hasMore ? 1 : 0),
                            itemBuilder: (_, i) {
                              if (i == membersList.length) {
                                return Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Center(
                                    child: loadingMore
                                        ? CircularProgressIndicator(color: AppTheme.borderColor(context))
                                        : const SizedBox.shrink(),
                                  ),
                                );
                              }

                              final m = membersList[i];
                              final name = m['name'] ?? 'Member';
                              final email = m['email'] ?? '';
                              final status = m['status'] ?? 'active';
                              final int userId = (m['id'] as num?)?.toInt() ?? 0;
                              final isNew = _isNewMember(m['created_at']);
                              final joinedStr = _formatJoinedDate(m['created_at']);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.card(context),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isNew ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.15),
                                    width: isNew ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: AppTheme.borderColor(context),
                                      child: Text(
                                        name.isNotEmpty ? name[0].toUpperCase() : 'M',
                                        style: TextStyle(color: AppTheme.onAccent(context), fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  name,
                                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (isNew) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.borderColor(context),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    'NEW',
                                                    style: TextStyle(color: AppTheme.onAccent(context), fontSize: 9, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              ],
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: _getStatusColor(status).withOpacity(0.2),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  status.toUpperCase(),
                                                  style: TextStyle(color: _getStatusColor(status), fontSize: 9, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            email,
                                            style: TextStyle(color: Colors.grey[400], fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (joinedStr.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              joinedStr,
                                              style: TextStyle(color: Colors.grey[500], fontSize: 10),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),

                                    // Chat with Member Button
                                    IconButton(
                                      icon: Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.borderColor(context), size: 20),
                                      tooltip: 'Chat with Member',
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => AdminChatScreen(userId: userId, userName: name),
                                          ),
                                        );
                                      },
                                    ),

                                    // Account management is restricted; show a clear denial when tapped.
                                    IconButton(
                                      icon: const Icon(Icons.manage_accounts_outlined, color: Colors.grey, size: 20),
                                      tooltip: 'Manage Account',
                                      onPressed: () {
                                        if (!_requirePermission(context, 'members.manage')) return;
                                        _showMemberActionDialog(m);
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// FULL PAGE MANAGE HOME HERO BANNER & PHOTO / VIDEO SCREEN
// ============================================================================
class AdminBannerScreen extends StatefulWidget {
  const AdminBannerScreen({super.key});

  @override
  State<AdminBannerScreen> createState() => _AdminBannerScreenState();
}

class _AdminBannerScreenState extends State<AdminBannerScreen> {
  final _titleCtrl = TextEditingController(text: 'Modern Living\nStarts Here');
  final _subtitleCtrl = TextEditingController(text: 'Premium Furniture for Your Home');
  final _imageUrlCtrl = TextEditingController();
  final _videoUrlCtrl = TextEditingController();
  String _bannerType = 'photo'; // 'photo' or 'video'
  bool uploading = false;
  bool saving = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _titleCtrl.text = prefs.getString('banner_title') ?? 'Modern Living\nStarts Here';
      _subtitleCtrl.text = prefs.getString('banner_subtitle') ?? 'Premium Furniture for Your Home';
      _imageUrlCtrl.text = prefs.getString('banner_image_url') ?? '';
      _videoUrlCtrl.text = prefs.getString('banner_video_url') ?? '';

      // Try reading from 'banners' table first
      try {
        final bannerRes = await Supabase.instance.client
            .from('banners')
            .select()
            .eq('is_active', true)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (bannerRes != null) {
          if (bannerRes['title'] != null) _titleCtrl.text = bannerRes['title'];
          if (bannerRes['subtitle'] != null) _subtitleCtrl.text = bannerRes['subtitle'];
          final type = bannerRes['type']?.toString() ?? 'photo';
          final url = bannerRes['url']?.toString() ?? '';
          if (type == 'video') {
            _videoUrlCtrl.text = url;
            _bannerType = 'video';
          } else {
            _imageUrlCtrl.text = url;
            _bannerType = 'photo';
          }
        } else {
          final res = await Supabase.instance.client
              .from('store_settings')
              .select()
              .eq('key', 'home_banner')
              .maybeSingle();

          if (res != null) {
            if (res['title'] != null && res['title'].toString().isNotEmpty) _titleCtrl.text = res['title'];
            if (res['subtitle'] != null && res['subtitle'].toString().isNotEmpty) _subtitleCtrl.text = res['subtitle'];
            if (res['image_url'] != null) _imageUrlCtrl.text = res['image_url'];
            if (res['video_url'] != null) _videoUrlCtrl.text = res['video_url'];
          }
        }
      } catch (_) {}
      
      if (_videoUrlCtrl.text.isNotEmpty && _imageUrlCtrl.text.isEmpty) {
        _bannerType = 'video';
      } else if (_imageUrlCtrl.text.isNotEmpty) {
        _bannerType = 'photo';
      }
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _saveSettings() async {
    setState(() => saving = true);

    if (_bannerType == 'photo') {
      _videoUrlCtrl.clear();
    } else {
      _imageUrlCtrl.clear();
    }

    final title = _titleCtrl.text.trim();
    final subtitle = _subtitleCtrl.text.trim();
    final imageUrl = _imageUrlCtrl.text.trim();
    final videoUrl = _videoUrlCtrl.text.trim();
    final selectedUrl = _bannerType == 'video' ? videoUrl : imageUrl;

    if (selectedUrl.isEmpty) {
      TopToast.show(context, 'Please upload or select a valid media file first', type: ToastType.warning);
      setState(() => saving = false);
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('banner_title', title);
      await prefs.setString('banner_subtitle', subtitle);
      await prefs.setString('banner_image_url', imageUrl);
      await prefs.setString('banner_video_url', videoUrl);

      // Save to 'banners' table
      try {
        await Supabase.instance.client.from('banners').insert({
          'url': selectedUrl,
          'type': _bannerType,
          'is_active': true,
          'title': title,
          'subtitle': subtitle,
        });
      } catch (_) {
        try {
          await Supabase.instance.client.from('banners').upsert({
            'url': selectedUrl,
            'type': _bannerType,
            'is_active': true,
            'title': title,
            'subtitle': subtitle,
          });
        } catch (_) {}
      }

      // Sync to 'store_settings'
      try {
        await Supabase.instance.client.from('store_settings').upsert({
          'key': 'home_banner',
          'title': title,
          'subtitle': subtitle,
          'image_url': imageUrl,
          'video_url': videoUrl,
        });
      } catch (_) {}

      if (!mounted) return;
      TopToast.show(context, 'Home Banner saved & synchronized successfully!', type: ToastType.success);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      TopToast.show(context, 'Failed to save settings: $e', type: ToastType.error);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final file = File(pickedFile.path);
      final length = await file.length();
      if (length > 10 * 1024 * 1024) {
        TopToast.show(context, 'Image file size exceeds 10MB limit.', type: ToastType.error);
        return;
      }

      setState(() => uploading = true);
      try {
        final fileName = 'banner_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await Supabase.instance.client.storage.from('banners').upload(fileName, file);
        final publicUrl = Supabase.instance.client.storage.from('banners').getPublicUrl(fileName);
        setState(() => _imageUrlCtrl.text = publicUrl);
        TopToast.show(context, 'Banner photo uploaded successfully!', type: ToastType.success);
      } catch (e) {
        TopToast.show(context, 'Banner upload failed: $e', type: ToastType.error);
      } finally {
        if (mounted) setState(() => uploading = false);
      }
    }
  }

  bool uploadingVideo = false;

  Future<void> _pickVideo() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickVideo(source: ImageSource.gallery);
    if (pickedFile != null) {
      final file = File(pickedFile.path);
      final length = await file.length();
      if (length > 10 * 1024 * 1024) { // 10MB file size limit
        TopToast.show(
          context,
          'Video file size exceeds 10MB limit. Please choose a smaller video.',
          type: ToastType.error,
        );
        return;
      }

      setState(() => uploadingVideo = true);
      try {
        final fileName = 'banner_video_${DateTime.now().millisecondsSinceEpoch}.mp4';
        await Supabase.instance.client.storage.from('banners').upload(fileName, file);
        final publicUrl = Supabase.instance.client.storage.from('banners').getPublicUrl(fileName);
        setState(() => _videoUrlCtrl.text = publicUrl);
        TopToast.show(context, 'Banner video uploaded successfully!', type: ToastType.success);
      } catch (e) {
        TopToast.show(context, 'Video upload failed: $e', type: ToastType.error);
      } finally {
        if (mounted) setState(() => uploadingVideo = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawImageUrl = _imageUrlCtrl.text.trim();
    final rawVideoUrl = _videoUrlCtrl.text.trim();

    final ytId = extractYouTubeId(rawVideoUrl);
    final displayUrl = (_bannerType == 'video' && ytId != null)
        ? 'https://img.youtube.com/vi/$ytId/hqdefault.jpg'
        : (_bannerType == 'video'
            ? rawVideoUrl
            : (rawImageUrl.isNotEmpty ? rawImageUrl : (ytId != null ? 'https://img.youtube.com/vi/$ytId/hqdefault.jpg' : '')));
    final hasDisplayImage = displayUrl.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Manage Home Banner & Photo', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Live Card Preview', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  // Live Preview Card
                  Container(
                    height: 160,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: (rawVideoUrl.isNotEmpty || hasDisplayImage) ? Colors.black : null,
                      gradient: (rawVideoUrl.isNotEmpty || hasDisplayImage)
                          ? null
                          : LinearGradient(
                              colors: [AppTheme.borderColor(context).withOpacity(0.35), AppTheme.card(context)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4), width: 1.5),
                    ),
                    child: Stack(
                      children: [
                        if (_bannerType == 'video' && rawVideoUrl.isNotEmpty)
                          Positioned.fill(
                            child: BannerVideoPlayer(videoUrl: rawVideoUrl),
                          )
                        else if (hasDisplayImage)
                          Positioned.fill(
                            child: buildProductImage(
                              displayUrl,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: (hasDisplayImage || rawVideoUrl.isNotEmpty)
                                      ? [
                                          Colors.black.withOpacity(0.70),
                                          Colors.black.withOpacity(0.40),
                                          Colors.black.withOpacity(0.20),
                                        ]
                                      : [
                                          AppTheme.borderColor(context).withOpacity(0.3),
                                          AppTheme.card(context),
                                        ],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (!hasDisplayImage && rawVideoUrl.isEmpty)
                          Positioned(
                            right: 10,
                            bottom: 0,
                            child: Icon(Icons.weekend, size: 100, color: AppTheme.borderColor(context).withOpacity(0.2)),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_titleCtrl.text.isNotEmpty) ...[
                                Text(
                                  _titleCtrl.text,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.2, color: Colors.white),
                                ),
                                const SizedBox(height: 6),
                              ],
                              if (_subtitleCtrl.text.isNotEmpty) ...[
                                Text(
                                  _subtitleCtrl.text,
                                  style: TextStyle(color: Colors.grey[300], fontSize: 12),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Media Type Selector (Photo vs Video)
                  const Text('Select Banner Media Type', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.image_outlined, size: 18, color: _bannerType == 'photo' ? Colors.black : AppTheme.borderColor(context)),
                                const SizedBox(width: 8),
                                Text('Banner Photo', style: TextStyle(fontWeight: FontWeight.bold, color: _bannerType == 'photo' ? Colors.black : Colors.white)),
                              ],
                            ),
                          ),
                          selected: _bannerType == 'photo',
                          selectedColor: AppTheme.borderColor(context),
                          backgroundColor: AppTheme.card(context),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: _bannerType == 'photo' ? AppTheme.borderColor(context) : Colors.grey[800]!)),
                          onSelected: (val) {
                            if (val) {
                              setState(() {
                                _bannerType = 'photo';
                                _videoUrlCtrl.clear();
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.video_library_rounded, size: 18, color: _bannerType == 'video' ? Colors.black : AppTheme.borderColor(context)),
                                const SizedBox(width: 8),
                                Text('Banner Video', style: TextStyle(fontWeight: FontWeight.bold, color: _bannerType == 'video' ? Colors.black : Colors.white)),
                              ],
                            ),
                          ),
                          selected: _bannerType == 'video',
                          selectedColor: AppTheme.borderColor(context),
                          backgroundColor: AppTheme.card(context),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: _bannerType == 'video' ? AppTheme.borderColor(context) : Colors.grey[800]!)),
                          onSelected: (val) {
                            if (val) {
                              setState(() {
                                _bannerType = 'video';
                                _imageUrlCtrl.clear();
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Conditional Inputs (Photo vs Video)
                  if (_bannerType == 'photo') ...[
                    // Upload Photo Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.borderColor(context),
                          side: BorderSide(color: AppTheme.borderColor(context)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: uploading
                            ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.borderColor(context)))
                            : const Icon(Icons.add_a_photo_outlined),
                        label: Text(uploading ? 'Uploading Photo...' : 'Upload Banner Photo from Gallery', style: const TextStyle(fontWeight: FontWeight.bold)),
                        onPressed: uploading ? null : _pickPhoto,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    // Upload Video Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.borderColor(context),
                          side: BorderSide(color: AppTheme.borderColor(context)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: uploadingVideo
                            ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.borderColor(context)))
                            : const Icon(Icons.video_library_outlined),
                        label: Text(uploadingVideo ? 'Uploading Video...' : 'Upload Banner Video from Gallery', style: const TextStyle(fontWeight: FontWeight.bold)),
                        onPressed: uploadingVideo ? null : _pickVideo,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Title Field
                  TextField(
                    controller: _titleCtrl,
                    maxLines: 2,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Banner Title (e.g. Modern Living Starts Here)',
                      labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                      filled: true,
                      fillColor: AppTheme.card(context),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Subtitle Field
                  TextField(
                    controller: _subtitleCtrl,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Banner Subtitle (e.g. Premium Furniture for Your Home)',
                      labelStyle: TextStyle(color: AppTheme.borderColor(context)),
                      filled: true,
                      fillColor: AppTheme.card(context),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.borderColor(context),
                        foregroundColor: AppTheme.onAccent(context),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: saving ? null : _saveSettings,
                      child: saving
                          ? const CircularProgressIndicator(color: Colors.black)
                          : const Text('Save Banner Settings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}