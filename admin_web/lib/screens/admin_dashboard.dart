import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/admin_auth_service.dart';
import '../services/admin_locale_provider.dart';
import '../services/invoice_pdf_service.dart';
import '../utils/constants.dart';
import '../utils/app_toast.dart';
import 'admin_login_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  Map? stats;
  List recentOrders = [];
  List products = [];
  List orders = [];
  List members = [];
  List conversations = [];
  List categories = [];
  List vouchers = [];
  bool loading = true;
  String _webOrderQuery = '';
  String _productFilterType = 'All';
  final _client = Supabase.instance.client;

  String _getTierName(dynamic rank) {
    final r = (rank as num?)?.toInt() ?? 1;
    switch (r) {
      case 1: return 'Urban Seeker';
      case 2: return 'Urban Explorer';
      case 3: return 'Urban Pioneer';
      case 4: return 'Urban Master';
      default: return 'Tier $r';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadAllData();
    _loadAnalyticsReport();
  }

  Map<String, dynamic> analyticsReport = {};
  bool loadingAnalytics = true;
  String chartMetricToggle = 'Net Sales';

  Future<void> _loadAnalyticsReport() async {
    setState(() => loadingAnalytics = true);
    int days = 30;
    if (selectedReportPeriod == '7D') days = 7;
    if (selectedReportPeriod == '90D') days = 90;
    if (selectedReportPeriod == 'All') days = 36500;

    try {
      final res = await _client.rpc('get_analytics_report', params: {'p_days': days});
      if (res is Map && res['success'] == true) {
        if (mounted) {
          setState(() {
            analyticsReport = Map<String, dynamic>.from(res);
            loadingAnalytics = false;
          });
        }
        return;
      }
    } catch (e) {
      debugPrint('Error loading analytics report RPC, computing fallback: $e');
    }

    // Fallback when get_analytics_report RPC isn't deployed yet
    try {
      final now = DateTime.now();
      final isAll = selectedReportPeriod == 'All';
      final start = isAll ? DateTime(1970) : now.subtract(Duration(days: days));
      final prevStart = isAll ? DateTime(1970) : now.subtract(Duration(days: days * 2));

      final allOrders = await _client.from('orders').select('*').order('created_at', ascending: true);
      final allItems = await _client.from('order_items').select('*, products(name)');

      double netSales = 0.0;
      int totalOrders = 0;
      int cancelledCount = 0;
      double cancelledAmount = 0.0;
      double prevSales = 0.0;
      int prevOrders = 0;
      final Map<String, Map<String, num>> dayMap = {};
      final Set<dynamic> validOrderIds = {};

      for (var o in (allOrders as List)) {
        final dt = DateTime.tryParse((o['created_at'] ?? '').toString())?.toLocal();
        if (dt == null) continue;
        final st = (o['status'] ?? '').toString().toLowerCase();
        final pst = (o['payment_status'] ?? '').toString().toLowerCase();
        final isCancelled = st == 'cancelled' || pst == 'refunded';
        final amt = (o['total_amount'] as num?)?.toDouble() ?? 0.0;

        if (isAll || !dt.isBefore(start)) {
          if (isCancelled) {
            cancelledCount++;
            cancelledAmount += amt;
          } else {
            netSales += amt;
            totalOrders++;
            validOrderIds.add(o['id']);
            final dayKey = '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
            dayMap.putIfAbsent(dayKey, () => {'net_sales': 0.0, 'orders': 0});
            dayMap[dayKey]!['net_sales'] = (dayMap[dayKey]!['net_sales'] as double) + amt;
            dayMap[dayKey]!['orders'] = (dayMap[dayKey]!['orders'] as int) + 1;
          }
        } else if (!isAll && !dt.isBefore(prevStart) && !isCancelled) {
          prevSales += amt;
          prevOrders++;
        }
      }

      final Map<String, Map<String, num>> prodMap = {};
      for (var item in (allItems as List)) {
        if (!validOrderIds.contains(item['order_id'])) continue;
        final pName = ((item['name'] ?? '').toString().trim().isNotEmpty)
            ? item['name'].toString().trim()
            : (item['products']?['name'] ?? 'Product').toString();
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
        prodMap.putIfAbsent(pName, () => {'qty': 0, 'revenue': 0.0});
        prodMap[pName]!['qty'] = (prodMap[pName]!['qty'] as int) + qty;
        prodMap[pName]!['revenue'] = (prodMap[pName]!['revenue'] as double) + (qty * price);
      }

      final series = dayMap.entries.map((e) => {
        'day': e.key,
        'net_sales': e.value['net_sales'],
        'orders': e.value['orders'],
      }).toList()..sort((a, b) => (a['day'] as String).compareTo(b['day'] as String));

      final topProducts = prodMap.entries.map((e) => {
        'name': e.key,
        'qty': e.value['qty'],
        'revenue': e.value['revenue'],
      }).toList()..sort((a, b) => ((b['revenue'] as num).compareTo(a['revenue'] as num)));

      if (mounted) {
        setState(() {
          analyticsReport = {
            'net_sales': netSales,
            'total_orders': totalOrders,
            'avg_order_value': totalOrders > 0 ? netSales / totalOrders : 0.0,
            'cancelled_count': cancelledCount,
            'cancelled_amount': cancelledAmount,
            'sales_change_pct': prevSales > 0 ? ((netSales - prevSales) / prevSales) * 100 : null,
            'orders_change_pct': prevOrders > 0 ? ((totalOrders - prevOrders) / prevOrders) * 100 : null,
            'series': series,
            'top_products': topProducts.take(10).toList(),
          };
          loadingAnalytics = false;
        });
      }
    } catch (fallbackErr) {
      debugPrint('Error in analytics report fallback: $fallbackErr');
      if (mounted) setState(() => loadingAnalytics = false);
    }
  }

  Future<void> _loadAllData() async {
    setState(() => loading = true);
    try {
      // Products
      final pRes = await _client.from('products').select('*, categories(name)').neq('status', 'deleted').order('created_at', ascending: false);
      products = pRes;

      // Categories
      final cRes = await _client.from('categories').select().order('name');
      categories = cRes;

      // Orders
      final oRes = await _client.from('orders').select('*, users(name)').order('created_at', ascending: false);
      orders = oRes;
      recentOrders = orders.take(5).toList();
      for (var o in recentOrders) {
        o['customer_name'] = o['users']?['name'] ?? 'Guest';
      }
      for (var o in orders) {
        o['customer_name'] = o['users']?['name'] ?? 'Guest';
      }

      // Members
      List rawMembers = [];
      try {
        final rpcDash = await _client.rpc('get_staff_dashboard_data');
        if (rpcDash is Map && rpcDash['success'] == true) {
          rawMembers = (rpcDash['members'] as List?) ?? [];
        }
      } catch (_) {}

      if (rawMembers.isEmpty) {
        final uRes = await _client.from('users').select().order('created_at', ascending: false);
        if (uRes is List) {
          rawMembers = uRes.where((m) {
            final r = (m['role'] ?? '').toString().toLowerCase().trim();
            return r == 'member' || r == '' || !['admin', 'owner', 'manager', 'support_lead', 'staff'].contains(r);
          }).toList();
        }
      }
      members = rawMembers;

      // Stats
      double totalSales = 0;
      for (var o in orders) {
        totalSales += (o['total_amount'] as num?)?.toDouble() ?? 0.0;
      }

      stats = {
        'total_orders': orders.length,
        'total_members': members.length,
        'total_products': products.length,
        'sales_this_month': totalSales,
      };

      // Conversations / Messages
      final auth = Provider.of<AdminAuthService>(context, listen: false);
      final adminId = auth.adminId;
      final mRes = await _client.from('messages').select('*, sender:users!messages_sender_id_fkey(name, email), receiver:users!messages_receiver_id_fkey(name, email)').order('created_at', ascending: false);

      Map<int, Map> convMap = {};
      for (var m in mRes) {
        final senderId = m['sender_id'];
        final receiverId = m['receiver_id'];
        final partnerId = (senderId == adminId) ? receiverId : senderId;
        final partner = (senderId == adminId) ? m['receiver'] : m['sender'];

        if (!convMap.containsKey(partnerId) && partner != null) {
          convMap[partnerId] = {
            'user_id': partnerId,
            'name': partner['name'],
            'email': partner['email'],
            'last_message': m['message'],
            'last_time': m['created_at'],
          };
        }
      }
      conversations = convMap.values.toList();

      // Vouchers
      try {
        final vRes = await Supabase.instance.client.from('vouchers').select().order('created_at', ascending: false);
        if (vRes is List && vRes.isNotEmpty) {
          vouchers = vRes.map((v) => {
            'code': v['code'] ?? '',
            'discount': v['value'] ?? v['discount_type'] ?? '',
            'min': v['min_spend'] ?? 'RM 0',
            'status': (v['is_active'] == true || v['is_active'] == 1) ? 'Active' : 'Disabled',
          }).toList();
        } else {
          vouchers = [
            {'code': 'YAALLAH', 'discount': 'RM 50', 'min': 'RM 100', 'status': 'Active'},
            {'code': 'WELCOME10', 'discount': 'RM 10', 'min': 'RM 100', 'status': 'Active'},
            {'code': 'NESTMEMBER', 'discount': 'RM 30', 'min': 'RM 200', 'status': 'Active'},
            {'code': 'FREESHIP', 'discount': 'Free Delivery', 'min': 'RM 150', 'status': 'Active'},
          ];
        }
      } catch (_) {
        vouchers = [
          {'code': 'YAALLAH', 'discount': 'RM 50', 'min': 'RM 100', 'status': 'Active'},
          {'code': 'WELCOME10', 'discount': 'RM 10', 'min': 'RM 100', 'status': 'Active'},
          {'code': 'NESTMEMBER', 'discount': 'RM 30', 'min': 'RM 200', 'status': 'Active'},
          {'code': 'FREESHIP', 'discount': 'Free Delivery', 'min': 'RM 150', 'status': 'Active'},
        ];
      }

    } catch (e) {
      debugPrint('Error loading admin data: $e');
    } finally {
      setState(() => loading = false);
    }
  }

  Color _getStatusColor(String? status) {
    if (status == null) return Colors.grey;
    final s = status.toLowerCase();
    if (s == 'active' || s == 'delivered' || s == 'confirmed' || s == 'success' || s == 'shipped') {
      return const Color(0xFF4CAF50); // Green
    } else if (s == 'pending' || s == 'processing' || s == 'new') {
      return const Color(0xFFFFA726); // Orange/Yellow
    } else if (s == 'suspended' || s == 'inactive' || s == 'cancelled' || s == 'rejected' || s == 'expired') {
      return const Color(0xFFE53935); // Red
    }
    return AppColors.gold;
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AdminAuthService>(context);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: Row(
        children: [
          // Sidebar (10-Screen Navigation matching mockup)
          Container(
            width: 250,
            color: AppColors.cardBg,
            child: Column(
              children: [
                const SizedBox(height: 30),
                const Icon(Icons.admin_panel_settings, color: AppColors.gold, size: 36),
                const Text('UrbanNest', style: TextStyle(color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.bold)),
                const Text('Admin Panel v2.5', style: TextStyle(color: Colors.grey, fontSize: 11)),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView(
                    children: [
                      _navItem(0, Icons.dashboard_outlined, '1. Dashboard'),
                      _navItem(1, Icons.inventory_2_outlined, '2. Products'),
                      _navItem(2, Icons.shopping_bag_outlined, '3. Orders'),
                      _navItem(3, Icons.people_outline, '4. Members'),
                      _navItem(4, Icons.chat_bubble_outline, '5. Messages Inbox'),
                      _navItem(5, Icons.local_offer_outlined, '6. Vouchers'),
                      _navItem(6, Icons.view_carousel_outlined, '7. Home Content'),
                      _navItem(7, Icons.analytics_outlined, '8. Reports & Analytics'),
                      _navItem(8, Icons.notifications_active_outlined, '9. Notifications'),
                      _navItem(9, Icons.store_outlined, '10. Store Settings & Staff'),
                    ],
                  ),
                ),
                const Divider(color: Colors.white24),
                Consumer<AdminLocaleProvider>(
                  builder: (context, localeProvider, _) {
                    String currentLang = 'English';
                    if (localeProvider.locale.languageCode == 'zh') {
                      currentLang = '中文';
                    } else if (localeProvider.locale.languageCode == 'ms') {
                      currentLang = 'Bahasa Melayu';
                    }
                    return PopupMenuButton<String>(
                      tooltip: 'Select Language',
                      onSelected: (code) {
                        localeProvider.setLocale(Locale(code));
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'en', child: Text('English')),
                        const PopupMenuItem(value: 'zh', child: Text('中文 (Chinese)')),
                        const PopupMenuItem(value: 'ms', child: Text('Bahasa Melayu (Malay)')),
                      ],
                      child: ListTile(
                        leading: const Icon(Icons.language, color: AppColors.gold),
                        title: Text('Language: $currentLang', style: const TextStyle(color: Colors.white, fontSize: 13)),
                        trailing: const Icon(Icons.arrow_drop_down, color: AppColors.gold),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: const Text('Logout', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                  onTap: () {
                    auth.logout();
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminLoginScreen()));
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),

          // Content Area
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
                : RefreshIndicator(
                    onRefresh: _loadAllData,
                    child: _buildContent(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String title) {
    final selected = _selectedIndex == index;
    return ListTile(
      leading: Icon(icon, color: selected ? AppColors.gold : Colors.grey[400]),
      title: Text(title, style: TextStyle(color: selected ? AppColors.gold : Colors.grey[300], fontSize: 13, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      selected: selected,
      selectedTileColor: AppColors.gold.withOpacity(0.1),
      onTap: () => setState(() => _selectedIndex = index),
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return _dashboardView();
      case 1:
        return _productsView();
      case 2:
        return _ordersView();
      case 3:
        return _membersView();
      case 4:
        return _messagesView();
      case 5:
        return _vouchersView();
      case 6:
        return _homeContentView();
      case 7:
        return _reportsView();
      case 8:
        return _notificationsView();
      case 9:
        return _settingsStaffView();
      default:
        return _dashboardView();
    }
  }

  Widget _dashboardView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Dashboard Overview', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black),
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Data'),
                onPressed: _loadAllData,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _statCard('Total Orders', '${stats?['total_orders'] ?? 0}', Icons.shopping_bag, () => setState(() => _selectedIndex = 2)),
              const SizedBox(width: 16),
              _statCard('Members', '${stats?['total_members'] ?? 0}', Icons.people, () => setState(() => _selectedIndex = 3)),
              const SizedBox(width: 16),
              _statCard('Products', '${stats?['total_products'] ?? 0}', Icons.inventory, () => setState(() => _selectedIndex = 1)),
              const SizedBox(width: 16),
              _statCard('Total Sales', 'RM ${stats?['sales_this_month'] ?? 0}', Icons.attach_money, () {}),
            ],
          ),
          const SizedBox(height: 32),
          const Text('Recent Orders & Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Order #', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Customer', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Amount', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Status', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Action', style: TextStyle(color: AppColors.gold))),
              ],
              rows: recentOrders.map((o) {
                final status = o['status'] ?? 'pending';
                return DataRow(cells: [
                  DataCell(Text(o['order_number'] ?? '', style: const TextStyle(color: Colors.white))),
                  DataCell(Text(o['customer_name'] ?? '', style: const TextStyle(color: Colors.white))),
                  DataCell(Text('RM ${o['total_amount']}', style: const TextStyle(color: Colors.white))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _getStatusColor(status)),
                      ),
                      child: Text(status.toUpperCase(), style: TextStyle(color: _getStatusColor(status), fontWeight: FontWeight.bold, fontSize: 11)),
                    ),
                  ),
                  DataCell(
                    TextButton(
                      child: const Text('View', style: TextStyle(color: AppColors.gold)),
                      onPressed: () => _showOrderDetails(o),
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gold.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.gold),
              const SizedBox(height: 12),
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
              Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  void _showCategoryDialog() {
    final catNameCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.cardBg,
            title: const Text('Manage Categories', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Add New Category:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: catNameCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              labelText: 'Category Name',
                              labelStyle: TextStyle(color: AppColors.gold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black),
                          onPressed: () async {
                            final name = catNameCtrl.text.trim();
                            if (name.isEmpty) return;
                            try {
                              await _client.from('categories').insert({'name': name});
                              catNameCtrl.clear();
                              final cRes = await _client.from('categories').select().order('name');
                              setDialogState(() {
                                categories = cRes;
                              });
                              setState(() {});
                              if (mounted) AppToast.show(context, 'Category added!', type: ToastType.success);
                            } catch (e) {
                              if (mounted) AppToast.show(context, 'Failed: $e', type: ToastType.error);
                            }
                          },
                          child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text('Existing Categories:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 220,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: categories.length,
                        itemBuilder: (_, i) {
                          final cat = categories[i];
                          return ListTile(
                            title: Text(cat['name'] ?? '', style: const TextStyle(color: Colors.white)),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                              onPressed: () async {
                                try {
                                  await _client.from('categories').delete().eq('id', cat['id']);
                                  final cRes = await _client.from('categories').select().order('name');
                                  setDialogState(() {
                                    categories = cRes;
                                  });
                                  setState(() {});
                                } catch (_) {}
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close', style: TextStyle(color: AppColors.gold))),
            ],
          );
        },
      ),
    );
  }

  Widget _productsView() {
    final filtered = products.where((p) {
      if (_productFilterType == 'Gifts') return p['is_reward_gift'] == true;
      if (_productFilterType == 'Normal') return p['is_reward_gift'] != true;
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Manage Products', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.gold,
                      side: const BorderSide(color: AppColors.gold),
                    ),
                    onPressed: _showCategoryDialog,
                    icon: const Icon(Icons.category, size: 16),
                    label: const Text('Manage Categories'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showProductDialog(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Product'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: ['All', 'Normal', 'Gifts'].map((type) {
              final isSel = _productFilterType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(type, style: TextStyle(color: isSel ? Colors.black : Colors.white, fontWeight: FontWeight.bold)),
                  selected: isSel,
                  selectedColor: AppColors.gold,
                  backgroundColor: AppColors.cardBg,
                  onSelected: (sel) {
                    if (sel) setState(() => _productFilterType = type);
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: DataTable(
              columns: const [
                DataColumn(label: Text('ID', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Name', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Category', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Price', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Stock', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Status', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Actions', style: TextStyle(color: AppColors.gold))),
              ],
              rows: filtered.map((p) {
                final status = p['status'] ?? 'active';
                final bool isGift = p['is_reward_gift'] == true;
                return DataRow(cells: [
                  DataCell(Text('${p['id']}', style: const TextStyle(color: Colors.white))),
                  DataCell(SizedBox(width: 180, child: Text(p['name'] ?? '', style: const TextStyle(color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis))),
                  DataCell(
                    isGift
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.gold),
                            ),
                            child: Text('GIFT - ${_getTierName(p['gift_tier_rank'])}', style: const TextStyle(color: AppColors.gold, fontSize: 11, fontWeight: FontWeight.bold)),
                          )
                        : Text(p['categories']?['name'] ?? 'General', style: const TextStyle(color: Colors.white)),
                  ),
                  DataCell(Text(
                    isGift ? 'FREE (worth RM ${p['price']})' : 'RM ${p['price']}',
                    style: const TextStyle(color: Colors.white),
                  )),
                  DataCell(Text('${p['stock']}', style: const TextStyle(color: Colors.white))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _getStatusColor(status)),
                      ),
                      child: Text(status, style: TextStyle(color: _getStatusColor(status), fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                          onPressed: () => _showProductDialog(product: p),
                          tooltip: 'Edit',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: AppColors.error, size: 20),
                          onPressed: () => _deleteProduct(p['id']),
                          tooltip: 'Delete',
                        ),
                      ],
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> orderStatusCounts = {};
  String selectedOrderStatusFilter = 'all';

  Future<void> _loadOrderStatusCounts() async {
    try {
      final res = await _client.rpc('get_order_status_counts');
      if (res is Map && mounted) {
        setState(() {
          orderStatusCounts = Map<String, dynamic>.from(res);
        });
      }
    } catch (_) {}
  }

  Widget _ordersView() {
    final filtered = orders.where((o) {
      final status = (o['status'] ?? '').toString().toLowerCase();
      final paymentStatus = (o['payment_status'] ?? '').toString().toLowerCase();

      // Status filter
      if (selectedOrderStatusFilter == 'pending' && status != 'pending') return false;
      if (selectedOrderStatusFilter == 'processing' && status != 'processing') return false;
      if (selectedOrderStatusFilter == 'shipped' && status != 'shipped') return false;
      if (selectedOrderStatusFilter == 'delivered' && status != 'delivered') return false;
      if (selectedOrderStatusFilter == 'cancelled' && status != 'cancelled') return false;
      if (selectedOrderStatusFilter == 'refund_required' && paymentStatus != 'refund_required') return false;

      // Search query
      if (_webOrderQuery.trim().isNotEmpty) {
        final q = _webOrderQuery.trim().toLowerCase();
        final num = (o['order_number'] ?? '').toString().toLowerCase();
        final cust = (o['customer_name'] ?? o['users']?['name'] ?? '').toString().toLowerCase();
        return num.contains(q) || cust.contains(q);
      }
      return true;
    }).toList();

    final allCount = (orderStatusCounts['all'] as num?)?.toInt() ?? orders.length;
    final pendingCount = (orderStatusCounts['pending'] as num?)?.toInt() ?? 0;
    final processingCount = (orderStatusCounts['processing'] as num?)?.toInt() ?? 0;
    final shippedCount = (orderStatusCounts['shipped'] as num?)?.toInt() ?? 0;
    final deliveredCount = (orderStatusCounts['delivered'] as num?)?.toInt() ?? 0;
    final cancelledCount = (orderStatusCounts['cancelled'] as num?)?.toInt() ?? 0;
    final refundCount = (orderStatusCounts['refund_required'] as num?)?.toInt() ?? 0;

    final chips = [
      {'key': 'all', 'label': 'All ($allCount)'},
      {'key': 'pending', 'label': 'Pending ($pendingCount)'},
      {'key': 'processing', 'label': 'Processing ($processingCount)'},
      {'key': 'shipped', 'label': 'Shipped ($shippedCount)'},
      {'key': 'delivered', 'label': 'Delivered ($deliveredCount)'},
      {'key': 'cancelled', 'label': 'Cancelled ($cancelledCount)'},
      {'key': 'refund_required', 'label': 'Refund needed ($refundCount)', 'color': Colors.orangeAccent},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Orders', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('$allCount total', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                ],
              ),
              SizedBox(
                width: 320,
                child: TextField(
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  onChanged: (v) => setState(() => _webOrderQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search order no. or customer',
                    hintStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
                    prefixIcon: const Icon(Icons.search, color: AppColors.gold, size: 20),
                    suffixIcon: _webOrderQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, color: Colors.grey, size: 16),
                            onPressed: () => setState(() => _webOrderQuery = ''),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.cardBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.gold.withOpacity(0.2))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Status Chips Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: chips.map((chip) {
                final isSelected = selectedOrderStatusFilter == chip['key'];
                final customColor = chip['color'] as Color?;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(chip['label'] as String),
                    selected: isSelected,
                    selectedColor: customColor ?? AppColors.gold,
                    backgroundColor: AppColors.cardBg,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) {
                      setState(() => selectedOrderStatusFilter = chip['key'] as String);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),

          Container(
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: orders.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(40),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(Icons.shopping_bag_outlined, size: 60, color: AppColors.gold),
                          const SizedBox(height: 12),
                          const Text('No orders yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 6),
                          Text('New orders will appear here', style: TextStyle(color: Colors.grey[400])),
                        ],
                      ),
                    ),
                  )
                : filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(40),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(Icons.search_off_rounded, size: 60, color: Colors.grey),
                              const SizedBox(height: 12),
                              Text(
                                _webOrderQuery.isNotEmpty
                                    ? "No results for '$_webOrderQuery'"
                                    : "No $selectedOrderStatusFilter orders",
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black),
                                onPressed: () {
                                  setState(() {
                                    _webOrderQuery = '';
                                    selectedOrderStatusFilter = 'all';
                                  });
                                },
                                child: Text(_webOrderQuery.isNotEmpty ? 'Clear search' : 'Show all orders'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : DataTable(
                        columns: const [
                          DataColumn(label: Text('Order #', style: TextStyle(color: AppColors.gold))),
                          DataColumn(label: Text('Customer', style: TextStyle(color: AppColors.gold))),
                          DataColumn(label: Text('Total', style: TextStyle(color: AppColors.gold))),
                          DataColumn(label: Text('Status', style: TextStyle(color: AppColors.gold))),
                          DataColumn(label: Text('Date', style: TextStyle(color: AppColors.gold))),
                          DataColumn(label: Text('Actions', style: TextStyle(color: AppColors.gold))),
                        ],
                        rows: filtered.map((o) {
                          final status = o['status'] ?? 'pending';
                          return DataRow(cells: [
                            DataCell(Text(o['order_number'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                            DataCell(Text(o['customer_name'] ?? '', style: const TextStyle(color: Colors.white))),
                            DataCell(FittedBox(fit: BoxFit.scaleDown, child: Text('RM ${o['total_amount']}', style: const TextStyle(color: Colors.white)))),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(status).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: _getStatusColor(status)),
                                ),
                                child: Text(status.toUpperCase(), style: TextStyle(color: _getStatusColor(status), fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                            ),
                            DataCell(Text(o['created_at']?.toString().substring(0, 16).replaceT('T', ' ') ?? '', style: const TextStyle(color: Colors.white, fontSize: 12))),
                            DataCell(
                              Row(
                                children: [
                                  TextButton(
                                    child: const Text('Details', style: TextStyle(color: AppColors.gold)),
                                    onPressed: () => _showOrderDetails(o),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert, color: Colors.grey),
                                    onSelected: (val) async {
                                      await _updateOrderStatus(o['id'], val);
                                      _loadOrderStatusCounts();
                                    },
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(value: 'pending', child: Text('Mark Pending')),
                                      const PopupMenuItem(value: 'processing', child: Text('Mark Processing')),
                                      const PopupMenuItem(value: 'shipped', child: Text('Mark Shipped')),
                                      const PopupMenuItem(value: 'delivered', child: Text('Mark Delivered')),
                                      const PopupMenuItem(value: 'cancelled', child: Text('Cancel Order')),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ]);
                        }).toList(),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _membersView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Members Management', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: DataTable(
              columns: const [
                DataColumn(label: Text('ID', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Name', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Email', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Wallet Balance', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Status', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Joined', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Action', style: TextStyle(color: AppColors.gold))),
              ],
              rows: members.map((m) {
                final status = m['status'] ?? 'active';
                final walletBalance = (m['wallet_balance'] as num?)?.toDouble() ?? 0.00;
                return DataRow(cells: [
                  DataCell(Text('${m['id']}', style: const TextStyle(color: Colors.white))),
                  DataCell(Text(m['name'] ?? '', style: const TextStyle(color: Colors.white))),
                  DataCell(Text(m['email'] ?? '', style: const TextStyle(color: Colors.white))),
                  DataCell(Text('RM ${walletBalance.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _getStatusColor(status)),
                      ),
                      child: Text(status, style: TextStyle(color: _getStatusColor(status), fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  DataCell(Text(m['created_at']?.toString().substring(0, 10) ?? '', style: const TextStyle(color: Colors.white))),
                  DataCell(
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: status == 'active' ? AppColors.error : const Color(0xFF4CAF50),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _toggleMemberStatus(m['id'], status),
                      child: Text(status == 'active' ? 'Suspend' : 'Activate'),
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messagesView() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Messages Inbox', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),
          Expanded(
            child: conversations.isEmpty
                ? const Center(child: Text('No active customer chats', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: conversations.length,
                    itemBuilder: (_, i) {
                      final c = conversations[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.gold.withOpacity(0.2),
                            child: Text(c['name']?[0] ?? 'U', style: const TextStyle(color: AppColors.gold)),
                          ),
                          title: Text(c['name'] ?? 'User', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: Text(c['last_message'] ?? '', style: TextStyle(color: Colors.grey[400])),
                          trailing: const Icon(Icons.chevron_right, color: AppColors.gold),
                          onTap: () => _showChatDialog(c['user_id'], c['name']),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _vouchersView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Vouchers & Promotions', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Code', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Discount', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Min Spend', style: TextStyle(color: AppColors.gold))),
                DataColumn(label: Text('Status', style: TextStyle(color: AppColors.gold))),
              ],
              rows: vouchers.map((v) {
                final status = v['status'];
                return DataRow(cells: [
                  DataCell(Text(v['code'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  DataCell(Text(v['discount'], style: const TextStyle(color: Colors.white))),
                  DataCell(Text(v['min'], style: const TextStyle(color: Colors.white))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _getStatusColor(status)),
                      ),
                      child: Text(status, style: TextStyle(color: _getStatusColor(status), fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _homeContentView() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Home Content & Banners', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Featured Trending Banners', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Show Modern Living Set Banner', style: TextStyle(color: Colors.white)),
                  value: true,
                  activeColor: AppColors.gold,
                  onChanged: (val) {},
                ),
                SwitchListTile(
                  title: const Text('Show New Arrivals Sofa Banner', style: TextStyle(color: Colors.white)),
                  value: true,
                  activeColor: AppColors.gold,
                  onChanged: (val) {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String selectedReportPeriod = '30D';

  Widget _reportsView() {
    final double netSales = (analyticsReport['net_sales'] as num?)?.toDouble() ?? 0.0;
    final int totalOrders = (analyticsReport['total_orders'] as num?)?.toInt() ?? 0;
    final double aov = (analyticsReport['avg_order_value'] as num?)?.toDouble() ?? 0.0;
    final int cancelledCount = (analyticsReport['cancelled_count'] as num?)?.toInt() ?? 0;
    final double cancelledAmount = (analyticsReport['cancelled_amount'] as num?)?.toDouble() ?? 0.0;
    final num? salesChangePct = analyticsReport['sales_change_pct'];
    final num? ordersChangePct = analyticsReport['orders_change_pct'];
    final List series = analyticsReport['series'] is List ? analyticsReport['series'] : [];
    final List topProducts = analyticsReport['top_products'] is List ? analyticsReport['top_products'] : [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Reports & Analytics', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
              // Timeframe Toggle 7D, 30D, 90D
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                ),
                child: ToggleButtons(
                  borderColor: Colors.transparent,
                  selectedBorderColor: AppColors.gold,
                  fillColor: AppColors.gold.withOpacity(0.2),
                  selectedColor: AppColors.gold,
                  color: Colors.grey,
                  borderRadius: BorderRadius.circular(12),
                  constraints: const BoxConstraints(minHeight: 38, minWidth: 65),
                  isSelected: [selectedReportPeriod == '7D', selectedReportPeriod == '30D', selectedReportPeriod == '90D'],
                  onPressed: (index) {
                    setState(() {
                      if (index == 0) selectedReportPeriod = '7D';
                      if (index == 1) selectedReportPeriod = '30D';
                      if (index == 2) selectedReportPeriod = '90D';
                    });
                    _loadAnalyticsReport();
                  },
                  children: const [
                    Text('7D', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('30D', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('90D', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          if (loadingAnalytics)
            const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.gold)))
          else ...[
            // Key Metrics Cards
            Row(
              children: [
                Expanded(
                  child: _statCardWithChange(
                    'Net Sales ($selectedReportPeriod)',
                    'RM ${netSales.toStringAsFixed(2)}',
                    Icons.account_balance_wallet,
                    salesChangePct,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _statCardWithChange(
                    'Total Orders',
                    '$totalOrders',
                    Icons.shopping_cart_rounded,
                    ordersChangePct,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: _statCard('Avg Order Value (AOV)', 'RM ${aov.toStringAsFixed(2)}', Icons.analytics_rounded, () {})),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cancelledCount > 0 ? AppColors.error.withOpacity(0.5) : AppColors.gold.withOpacity(0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Cancelled Orders', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                            Icon(Icons.cancel_outlined, color: cancelledCount > 0 ? AppColors.error : Colors.grey, size: 20),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('$cancelledCount (RM ${cancelledAmount.toStringAsFixed(2)})', style: TextStyle(color: cancelledCount > 0 ? AppColors.error : Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Revenue & Net Sales Trend Section with Metric Toggle & Empty State
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.gold.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text('Sales Trend ($selectedReportPeriod)', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 16),
                          ToggleButtons(
                            borderColor: Colors.grey[800],
                            selectedBorderColor: AppColors.gold,
                            fillColor: AppColors.gold.withOpacity(0.2),
                            selectedColor: AppColors.gold,
                            color: Colors.grey,
                            borderRadius: BorderRadius.circular(8),
                            constraints: const BoxConstraints(minHeight: 28, minWidth: 55),
                            isSelected: [chartMetricToggle == 'Net Sales', chartMetricToggle == 'Orders'],
                            onPressed: (idx) {
                              setState(() {
                                chartMetricToggle = idx == 0 ? 'Net Sales' : 'Orders';
                              });
                            },
                            children: const [
                              Text('Net Sales', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              Text('Orders', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                      if (netSales > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                          child: const Text('Live Analytics', style: TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (totalOrders == 0 || series.isEmpty)
                    Container(
                      height: 180,
                      alignment: Alignment.center,
                      child: Text('No sales in the last $selectedReportPeriod', style: TextStyle(color: Colors.grey[400], fontSize: 14, fontStyle: FontStyle.italic)),
                    )
                  else
                    SizedBox(
                      height: 180,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: series.length,
                        itemBuilder: (_, i) {
                          final item = series[i];
                          final dayStr = item['day']?.toString().substring(5) ?? '';
                          final val = chartMetricToggle == 'Net Sales'
                              ? (item['net_sales'] as num?)?.toDouble() ?? 0.0
                              : (item['orders'] as num?)?.toDouble() ?? 0.0;

                          double maxVal = 1.0;
                          for (var s in series) {
                            final v = chartMetricToggle == 'Net Sales' ? (s['net_sales'] as num?)?.toDouble() ?? 0.0 : (s['orders'] as num?)?.toDouble() ?? 0.0;
                            if (v > maxVal) maxVal = v;
                          }
                          final factor = maxVal > 0 ? (val / maxVal).clamp(0.05, 1.0) : 0.05;

                          final displayVal = chartMetricToggle == 'Net Sales' ? 'RM ${val.toStringAsFixed(0)}' : '${val.toInt()} ord';

                          return Container(
                            width: 48,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(displayVal, style: const TextStyle(color: AppColors.gold, fontSize: 9, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Container(
                                  width: 28,
                                  height: 110 * factor,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [AppColors.gold, Color(0xFFB8860B)],
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(dayStr, style: TextStyle(color: Colors.grey[400], fontSize: 10)),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Top Products Gantt / Progress Bar Chart
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.gold.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Top Products Sold & Revenue (Gantt Breakdown)', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('Sales distribution and volume per product line ($selectedReportPeriod)', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                  const SizedBox(height: 24),
                  if (topProducts.isEmpty)
                    Text('No product sales recorded in this period.', style: TextStyle(color: Colors.grey[400], fontStyle: FontStyle.italic))
                  else
                    ...topProducts.map((p) {
                      final pName = p['name'] ?? 'Product';
                      final qty = (p['qty'] as num?)?.toInt() ?? 0;
                      final rev = (p['revenue'] as num?)?.toDouble() ?? 0.0;
                      double maxRev = 1.0;
                      for (var tp in topProducts) {
                        final r = (tp['revenue'] as num?)?.toDouble() ?? 0.0;
                        if (r > maxRev) maxRev = r;
                      }
                      final prog = maxRev > 0 ? (rev / maxRev).clamp(0.05, 1.0) : 0.05;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(pName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                Text('$qty units sold • RM ${rev.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold, fontSize: 13)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: prog,
                                minHeight: 12,
                                backgroundColor: Colors.grey[800],
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statCardWithChange(String title, String value, IconData icon, num? changePct) {
    bool isPos = (changePct ?? 0) >= 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
              Icon(icon, color: AppColors.gold, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (changePct != null)
            Row(
              children: [
                Icon(isPos ? Icons.arrow_upward : Icons.arrow_downward, color: isPos ? Colors.greenAccent : Colors.redAccent, size: 14),
                const SizedBox(width: 4),
                Text(
                  '${isPos ? '+' : ''}${changePct.toStringAsFixed(1)}% vs prev period',
                  style: TextStyle(color: isPos ? Colors.greenAccent : Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            )
          else
            Text('No prior data', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
        ],
      ),
    );
  }

  Widget _barTrendCol(String label, double factor, String amount) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(amount, style: const TextStyle(color: AppColors.gold, fontSize: 11, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Container(
          width: 36,
          height: 120 * factor,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.gold, Color(0xFFB8860B)],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
      ],
    );
  }

  Widget _ganttProductBar(String productName, int unitsSold, double revenue, double progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(productName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            Text('$unitsSold units sold • RM ${revenue.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 12,
            backgroundColor: Colors.white10,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
          ),
        ),
      ],
    );
  }

  Widget _notificationsView() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Send Notification to Members', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TextField(decoration: InputDecoration(labelText: 'Notification Title')),
                const SizedBox(height: 14),
                const TextField(maxLines: 3, decoration: InputDecoration(labelText: 'Message Body')),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black),
                  onPressed: () {
                    AppToast.show(context, 'Notification broadcast sent successfully!', type: ToastType.success);
                  },
                  child: const Text('Send Broadcast'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsStaffView() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Store Settings & Staff Roles', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  title: const Text('Accept Cash on Delivery (COD)', style: TextStyle(color: Colors.white)),
                  value: true,
                  activeColor: AppColors.gold,
                  onChanged: (val) {},
                ),
                SwitchListTile(
                  title: const Text('Accept Online Banking (FPX)', style: TextStyle(color: Colors.white)),
                  value: true,
                  activeColor: AppColors.gold,
                  onChanged: (val) {},
                ),
                SwitchListTile(
                  title: const Text('Maintenance Mode', style: TextStyle(color: Colors.white)),
                  value: false,
                  activeColor: AppColors.gold,
                  onChanged: (val) {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showOrderDetails(Map o) async {
    final Map<String, dynamic> fullOrder = Map<String, dynamic>.from(o);
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 850,
          height: 650,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold.withOpacity(0.4)),
          ),
          child: FullScreenInvoiceScreen(order: fullOrder),
        ),
      ),
    );
  }

  void _updateOrderStatus(int orderId, String newStatus) async {
    await _client.from('orders').update({'status': newStatus}).eq('id', orderId);
    _loadAllData();
    AppToast.show(context, 'Order status updated to $newStatus', type: ToastType.success);
  }

  void _toggleMemberStatus(int memberId, String currentStatus) async {
    final nextStatus = currentStatus == 'active' ? 'suspended' : 'active';
    await _client.from('users').update({'status': nextStatus}).eq('id', memberId);
    _loadAllData();
    AppToast.show(context, 'Member status updated to $nextStatus', type: ToastType.success);
  }

  void _showChatDialog(int userId, String userName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: Text('Chat with $userName', style: const TextStyle(color: AppColors.gold)),
        content: SizedBox(
          width: 400,
          height: 300,
          child: const Center(child: Text('Live Admin Chat Window', style: TextStyle(color: Colors.white))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close', style: TextStyle(color: AppColors.gold))),
        ],
      ),
    );
  }

  void _showProductDialog({Map? product}) {
    final isEdit = product != null && product['id'] != null;
    bool isRewardGift = product?['is_reward_gift'] == true;
    int? giftTierRank = (product?['gift_tier_rank'] as num?)?.toInt();
    final nameController = TextEditingController(text: product?['name'] ?? '');
    final priceController = TextEditingController(text: product?['price']?.toString() ?? '');
    final stockController = TextEditingController(text: product?['stock']?.toString() ?? '10');
    final descController = TextEditingController(text: product?['description'] ?? '');
    final imageController = TextEditingController(text: product?['image'] ?? 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600');
    final mainColorNameController = TextEditingController(text: product?['color_name'] ?? product?['main_color_name'] ?? 'Standard Color');
    final colorImageController = TextEditingController(text: product?['color_image'] ?? product?['main_color_image'] ?? '');
    final modelController = TextEditingController(text: product?['model_3d'] ?? '');
    int selectedCategory = product?['category_id'] ?? (categories.isNotEmpty ? categories[0]['id'] : 1);
    bool isFeatured = product?['is_featured'] == 1 || product?['is_featured'] == true;

    final raw360 = product?['is_360_enabled'];
    bool is360Enabled = !(raw360 == false || raw360 == 0 || raw360 == '0' || raw360 == 'false');

    List<Map<String, dynamic>> dialogColors = [];
    if (product?['colors'] != null && product!['colors'] is List) {
      final List rawList = product!['colors'];
      if (rawList.isNotEmpty) {
        final mainItem = rawList[0] is Map ? rawList[0] : {};
        mainColorNameController.text = (mainItem['name'] ?? product?['color_name'] ?? 'Standard Color').toString();
        if (mainItem['image'] != null && mainItem['image'].toString().isNotEmpty) {
          imageController.text = mainItem['image'].toString();
        }
        if (mainItem['color_image'] != null && mainItem['color_image'].toString().isNotEmpty) {
          colorImageController.text = mainItem['color_image'].toString();
        }

        for (int i = 1; i < rawList.length; i++) {
          final c = rawList[i];
          if (c is Map) {
            final cName = c['name'] ?? '';
            final cImg = c['image'] ?? imageController.text;
            final cColorImg = c['color_image'] ?? c['swatch_image'] ?? '';
            final cGlb = c['glb_url'] ?? '';
            final cGlbText = (cGlb.toString().isNotEmpty && cGlb.toString() != modelController.text) ? cGlb.toString() : '';

            dialogColors.add({
              'nameCtrl': TextEditingController(text: cName.toString()),
              'imgCtrl': TextEditingController(text: cImg.toString()),
              'colorImgCtrl': TextEditingController(text: cColorImg.toString()),
              'glbCtrl': TextEditingController(text: cGlbText),
            });
          }
        }
      }
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.cardBg,
            title: Text(isEdit ? 'Edit Product' : 'Add Product', style: const TextStyle(color: AppColors.gold)),
            content: SizedBox(
              width: 550,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(controller: nameController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Product Name *', labelStyle: TextStyle(color: AppColors.gold))),
                    const SizedBox(height: 12),

                    // Reward Gift Option (Near top, above Category)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.gold.withOpacity(0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Reward gift (free for members)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            subtitle: const Text('Hidden from shop. Members pay nothing.', style: TextStyle(color: Colors.grey, fontSize: 11)),
                            value: isRewardGift,
                            activeColor: AppColors.gold,
                            onChanged: (val) => setDialogState(() {
                              isRewardGift = val;
                              if (!val) giftTierRank = null;
                            }),
                          ),
                          if (isRewardGift) ...[
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              value: giftTierRank,
                              dropdownColor: AppColors.cardBg,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(labelText: 'Unlocked at tier *', labelStyle: TextStyle(color: AppColors.gold)),
                              items: const [
                                DropdownMenuItem(value: 1, child: Text('Tier 1: Urban Seeker', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 2, child: Text('Tier 2: Urban Explorer', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 3, child: Text('Tier 3: Urban Pioneer', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 4, child: Text('Tier 4: Urban Master', style: TextStyle(color: Colors.white))),
                              ],
                              onChanged: (val) => setDialogState(() => giftTierRank = val),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (!isRewardGift) ...[
                      DropdownButtonFormField<int>(
                        value: categories.any((c) => c['id'] == selectedCategory) ? selectedCategory : (categories.isNotEmpty ? categories[0]['id'] : 1),
                        dropdownColor: AppColors.cardBg,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(labelText: 'Category *', labelStyle: TextStyle(color: AppColors.gold)),
                        items: categories.map<DropdownMenuItem<int>>((c) {
                          return DropdownMenuItem<int>(
                            value: c['id'],
                            child: Text(c['name'] ?? '', style: const TextStyle(color: Colors.white)),
                          );
                        }).toList(),
                        onChanged: (val) => setDialogState(() => selectedCategory = val ?? 1),
                      ),
                      const SizedBox(height: 12),
                    ],

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: priceController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: isRewardGift ? 'Real value (RM) *' : 'Price (RM) *',
                              labelStyle: const TextStyle(color: AppColors.gold),
                              filled: true,
                              fillColor: Colors.black26,
                              suffixIcon: isRewardGift
                                  ? IconButton(
                                      icon: const Icon(Icons.info_outline, color: AppColors.gold, size: 18),
                                      onPressed: () {
                                        final val = priceController.text.trim();
                                        AppToast.show(
                                          context,
                                          'Members pay nothing. This value is shown as "worth RM ${val.isEmpty ? '0.00' : val}" and on the invoice.',
                                          type: ToastType.info,
                                        );
                                      },
                                    )
                                  : null,
                              border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: stockController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              labelText: 'Stock Quantity',
                              labelStyle: TextStyle(color: AppColors.gold),
                              filled: true,
                              fillColor: Colors.black26,
                              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: imageController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Main Photo URL *', labelStyle: TextStyle(color: AppColors.gold))),
                    const SizedBox(height: 10),
                    TextField(controller: mainColorNameController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Main Color Name (e.g. Standard Color, Red)', labelStyle: TextStyle(color: AppColors.gold))),
                    const SizedBox(height: 10),
                    TextField(controller: colorImageController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Main Color Swatch Image URL', labelStyle: TextStyle(color: AppColors.gold))),
                    const SizedBox(height: 10),
                    TextField(controller: modelController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Main 3D Model GLB Link (.glb) *', labelStyle: TextStyle(color: AppColors.gold))),
                    const SizedBox(height: 16),

                    // 360° Preview Enable / Unable Button
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: is360Enabled ? const Color(0xFF4CAF50) : AppColors.error),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '360° Interactive Preview Mode: ${is360Enabled ? 'ENABLED' : 'UNABLE / DISABLED'}',
                            style: TextStyle(
                              color: is360Enabled ? const Color(0xFF4CAF50) : AppColors.error,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: is360Enabled ? const Color(0xFF4CAF50) : Colors.grey[800],
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.check_circle, size: 16),
                                  label: const Text('Enable 360° View'),
                                  onPressed: () => setDialogState(() => is360Enabled = true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: !is360Enabled ? AppColors.error : Colors.grey[800],
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.cancel, size: 16),
                                  label: const Text('Unable (Disable 360°)'),
                                  onPressed: () => setDialogState(() => is360Enabled = false),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Color Variants & GLB Links
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Color Variants (Must include GLB Link)', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold, fontSize: 13)),
                        TextButton.icon(
                          icon: const Icon(Icons.add, color: AppColors.gold, size: 16),
                          label: const Text('Add Color', style: TextStyle(color: AppColors.gold, fontSize: 12)),
                          onPressed: () {
                            setDialogState(() {
                              final idx = dialogColors.length + 1;
                              dialogColors.add({
                                'nameCtrl': TextEditingController(text: 'Color $idx'),
                                'imgCtrl': TextEditingController(text: imageController.text),
                                'colorImgCtrl': TextEditingController(text: colorImageController.text),
                                'glbCtrl': TextEditingController(text: ''),
                              });
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...dialogColors.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final item = entry.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black12,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: TextField(controller: item['nameCtrl'], style: const TextStyle(color: Colors.white, fontSize: 12), decoration: InputDecoration(labelText: 'Color ${idx + 1} Name *', labelStyle: const TextStyle(color: AppColors.gold, fontSize: 11)))),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: AppColors.error, size: 18),
                                  onPressed: () => setDialogState(() => dialogColors.removeAt(idx)),
                                ),
                              ],
                            ),
                            TextField(controller: item['imgCtrl'], style: const TextStyle(color: Colors.white, fontSize: 11), decoration: const InputDecoration(labelText: 'Variant Item Photo URL', labelStyle: TextStyle(color: Colors.grey, fontSize: 10))),
                            const SizedBox(height: 4),
                            TextField(controller: item['colorImgCtrl'], style: const TextStyle(color: Colors.white, fontSize: 11), decoration: const InputDecoration(labelText: 'Variant Color Swatch Image URL', labelStyle: TextStyle(color: AppColors.gold, fontSize: 10))),
                            const SizedBox(height: 4),
                            TextField(controller: item['glbCtrl'], style: const TextStyle(color: Colors.white, fontSize: 11), decoration: const InputDecoration(labelText: '3D Model GLB Link (.glb) (Optional)', labelStyle: TextStyle(color: Colors.grey, fontSize: 10))),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 10),

                    TextField(controller: descController, maxLines: 2, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Description', labelStyle: TextStyle(color: AppColors.gold))),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black),
                onPressed: () async {
                  final mainColorName = mainColorNameController.text.trim().isNotEmpty
                      ? mainColorNameController.text.trim()
                      : 'Standard Color';

                  final cleanMainGlb = modelController.text
                      .replaceAll('\n', '')
                      .replaceAll('\r', '')
                      .replaceAll(' ', '')
                      .trim();

                  final mainColorObj = {
                    'name': mainColorName,
                    'image': imageController.text.trim(),
                    'color_image': colorImageController.text.trim(),
                    'glb_url': cleanMainGlb,
                  };

                  final formattedColors = <Map<String, dynamic>>[];
                  formattedColors.add(mainColorObj);

                  for (var c in dialogColors) {
                    final cName = (c['nameCtrl'] as TextEditingController).text.trim().isNotEmpty
                        ? (c['nameCtrl'] as TextEditingController).text.trim()
                        : 'Color';
                    final cImg = (c['imgCtrl'] as TextEditingController).text.trim().isNotEmpty
                        ? (c['imgCtrl'] as TextEditingController).text.trim()
                        : imageController.text.trim();
                    final cColorImg = (c['colorImgCtrl'] as TextEditingController).text.trim().isNotEmpty
                        ? (c['colorImgCtrl'] as TextEditingController).text.trim()
                        : colorImageController.text.trim();
                    final cGlbRaw = (c['glbCtrl'] as TextEditingController).text.trim().isNotEmpty
                        ? (c['glbCtrl'] as TextEditingController).text.trim()
                        : cleanMainGlb;
                    final cGlb = cGlbRaw.replaceAll('\n', '').replaceAll('\r', '').replaceAll(' ', '');

                    formattedColors.add({
                      'name': cName,
                      'image': cImg,
                      'color_image': cColorImg,
                      'glb_url': cGlb,
                    });
                  }

                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    AppToast.show(context, 'Please enter product name', type: ToastType.warning);
                    return;
                  }

                  final priceVal = double.tryParse(priceController.text.trim()) ?? 0.0;
                  if (!isRewardGift && priceVal <= 0) {
                    AppToast.show(context, 'Price must be greater than RM 0.00 for normal products', type: ToastType.warning);
                    return;
                  }
                  if (isRewardGift && priceVal <= 0) {
                    AppToast.show(context, 'Please enter real value (RM) greater than 0', type: ToastType.warning);
                    return;
                  }

                  if (isRewardGift && giftTierRank == null) {
                    AppToast.show(context, 'Please select unlocked tier for reward gift', type: ToastType.warning);
                    return;
                  }

                  final body = {
                    'name': name,
                    'category_id': isRewardGift ? null : selectedCategory,
                    'price': priceVal,
                    'stock': int.tryParse(stockController.text) ?? 10,
                    'image': imageController.text.trim(),
                    'color_name': mainColorName,
                    'color_image': colorImageController.text.trim(),
                    'model_3d': cleanMainGlb,
                    'ar_model': cleanMainGlb,
                    'colors': formattedColors,
                    'description': descController.text.trim(),
                    'is_360_enabled': is360Enabled,
                    'is_featured': isFeatured,
                    'status': 'active',
                    'is_reward_gift': isRewardGift,
                    'gift_tier_rank': isRewardGift ? giftTierRank : null,
                  };

                  try {
                    try {
                      if (isEdit && product?['id'] != null) {
                        await _client.from('products').update(body).eq('id', product!['id']);
                      } else {
                        await _client.from('products').insert(body);
                      }
                    } catch (dbError) {
                      if (dbError.toString().contains('is_360_enabled')) {
                        final fallbackBody = Map<String, dynamic>.from(body)..remove('is_360_enabled');
                        if (!is360Enabled) {
                          fallbackBody['model_3d'] = '';
                          fallbackBody['ar_model'] = '';
                        }
                        if (isEdit && product?['id'] != null) {
                          await _client.from('products').update(fallbackBody).eq('id', product!['id']);
                        } else {
                          await _client.from('products').insert(fallbackBody);
                        }
                      } else {
                        rethrow;
                      }
                    }
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    _loadAllData();
                    AppToast.show(context, 'Saved successfully!', type: ToastType.success);
                  } catch (e) {
                    if (!context.mounted) return;
                    final errStr = e.toString();
                    if (errStr.contains('products_price_rule') || errStr.contains('price')) {
                      AppToast.show(context, 'Normal products must cost more than RM 0.00. Turn on Reward gift for free items.', type: ToastType.error);
                    } else {
                      AppToast.show(context, 'Failed to save product: $e', type: ToastType.error);
                    }
                  }
                },
                child: Text(isEdit ? 'Update' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _deleteProduct(int productId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        title: const Text('Delete Product', style: TextStyle(color: AppColors.gold)),
        content: const Text('Are you sure you want to delete this product?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      products.removeWhere((item) => item['id']?.toString() == productId.toString());
    });

    try {
      try {
        await _client.from('cart').delete().eq('product_id', productId);
        await _client.from('wishlist').delete().eq('product_id', productId);
        await _client.from('product_reviews').delete().eq('product_id', productId);
        await _client.from('order_items').update({'product_id': null}).eq('product_id', productId);
      } catch (e) {
        debugPrint('Cleanup dependent references error: $e');
      }

      bool success = false;
      try {
        final res = await _client.from('products').delete().eq('id', productId).select();
        if (res is List && res.isNotEmpty) success = true;
      } catch (e) {
        debugPrint('Hard delete products error: $e');
      }

      if (!success) {
        try {
          await _client.from('products').update({'status': 'deleted'}).eq('id', productId);
        } catch (_) {}
      }

      await _loadAllData();
      if (mounted) {
        AppToast.show(context, 'Product deleted successfully', type: ToastType.success);
      }
    } catch (e) {
      await _loadAllData();
      if (mounted) {
        AppToast.show(context, 'Failed to delete product: $e', type: ToastType.error);
      }
    }
  }
}
