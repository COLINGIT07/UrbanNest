import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/l10n_extension.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/badge_provider.dart';
import '../services/theme_service.dart';
import '../utils/constants.dart';
import '../utils/l10n_helpers.dart';
import '../widgets/badge_widgets.dart';
import 'login_screen.dart';
import 'order_tracking_screen.dart';

class OrdersTabScreen extends StatefulWidget {
  final VoidCallback? onStartShopping;
  final bool isRootTab;

  const OrdersTabScreen({
    super.key,
    this.onStartShopping,
    this.isRootTab = true,
  });

  @override
  State<OrdersTabScreen> createState() => _OrdersTabScreenState();
}

class _OrdersTabScreenState extends State<OrdersTabScreen> {
  List orders = [];
  bool loading = true;
  String _selectedFilter = 'All';
  RealtimeChannel? _ordersChannel;
  int? _lastUserId;
  int _loadVersion = 0;
  late final BadgeProvider _badgeProvider;

  final List<String> _filters = ['All', 'Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'];

  @override
  void initState() {
    super.initState();
    _badgeProvider = Provider.of<BadgeProvider>(context, listen: false);
    _badgeProvider.addListener(_onBadgesChanged);
    _loadOrders();
    _subscribeRealtime();
  }

  void _onBadgesChanged() {
    // Checkout updates the shared badge immediately; reload after all order
    // items have been written so the new pending order is complete.
    if (mounted) _loadOrders();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthService>(context);
    final currentId = auth.isLoggedIn ? auth.userId : 0;
    if (_lastUserId != currentId) {
      _lastUserId = currentId;
      _subscribeRealtime();
      _loadOrders();
    }
  }

  void _subscribeRealtime() {
    if (_ordersChannel != null) {
      Supabase.instance.client.removeChannel(_ordersChannel!);
      _ordersChannel = null;
    }

    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.isLoggedIn && auth.userId > 0) {
      _ordersChannel = Supabase.instance.client
          .channel('public:orders:tab_screen_${auth.userId}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: auth.userId,
            ),
            callback: (_) {
              if (mounted) _loadOrders();
            },
          )
          .subscribe();
    }
  }

  @override
  void dispose() {
    _badgeProvider.removeListener(_onBadgesChanged);
    if (_ordersChannel != null) {
      Supabase.instance.client.removeChannel(_ordersChannel!);
      _ordersChannel = null;
    }
    super.dispose();
  }

  Future<void> _loadOrders() async {
    final requestVersion = ++_loadVersion;
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn) {
      if (mounted) {
        setState(() {
          orders = [];
          loading = false;
        });
      }
      return;
    }

    final api = Provider.of<ApiService>(context, listen: false);
    final list = await api.getOrders(auth.userId);
    if (mounted && requestVersion == _loadVersion) {
      setState(() {
        orders = list;
        loading = false;
      });
    }
  }

  List get _filteredOrders {
    if (_selectedFilter == 'All') return orders;
    return orders.where((o) {
      final s = (o['status']?.toString() ?? '').toLowerCase();
      final filterLower = _selectedFilter.toLowerCase();
      if (filterLower == 'pending') return s == 'pending';
      if (filterLower == 'processing') {
        return s == 'processing' || s == 'confirmed';
      }
      return s == filterLower;
    }).toList();
  }

  String _localizedFilterLabel(String filter) {
    switch (filter) {
      case 'Pending':
        return context.l10n.statusPending;
      case 'Processing':
        return context.l10n.statusProcessing;
      case 'Shipped':
        return context.l10n.statusShipped;
      case 'Delivered':
        return context.l10n.statusDelivered;
      case 'Cancelled':
        return context.l10n.statusCancelled;
      default:
        return context.l10n.allOrderFilters;
    }
  }

  Color _getStatusColor(String? status) {
    if (status == null) return Colors.grey;
    final s = status.toLowerCase();
    if (s == 'cancelled' || s == 'rejected' || s == 'suspended') return Theme.of(context).colorScheme.error;
    if (s == 'delivered' || s == 'completed' || s == 'confirmed') return Colors.green;
    if (s == 'pending') return Colors.amber;
    if (s == 'processing' || s == 'shipped') return Colors.blue;
    return Colors.grey;
  }

  bool _hasOrderUnseen(Map o) {
    return Provider.of<BadgeProvider>(context, listen: false).isOrderUnseen(o);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    if (!auth.isLoggedIn) {
      return Scaffold(
        backgroundColor: AppTheme.bg(context),
        appBar: AppBar(
          backgroundColor: AppTheme.bg(context),
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: !widget.isRootTab,
          title: Text(
            context.l10n.myOrders,
            style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 20),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined, size: 72, color: AppTheme.borderColor(context).withOpacity(0.8)),
                const SizedBox(height: 16),
                Text(
                  context.l10n.signInRequired,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.pleaseSignInToContinue,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.subtext(context), fontSize: 14),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.borderColor(context),
                    foregroundColor: AppTheme.onAccent(context),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.login),
                  label: Text(context.l10n.signIn, style: const TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: !widget.isRootTab,
        title: Text(
          context.l10n.myOrders,
          style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: _filters.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: isSelected,
                      label: Text(_localizedFilterLabel(filter)),
                      labelStyle: TextStyle(
                        color: isSelected ? AppTheme.onAccent(context) : AppTheme.text(context),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      ),
                      selectedColor: AppTheme.borderColor(context),
                      backgroundColor: AppTheme.card(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected ? AppTheme.borderColor(context) : AppTheme.border(context),
                        ),
                      ),
                      onSelected: (bool selected) {
                        if (selected) {
                          setState(() => _selectedFilter = filter);
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            // Content
            Expanded(
              child: loading
                  ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                  : RefreshIndicator(
                      onRefresh: _loadOrders,
                      color: AppTheme.borderColor(context),
                      child: _filteredOrders.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                                Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.receipt_long_outlined,
                                        size: 72,
                                        color: Colors.grey.shade400,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        _selectedFilter == 'All'
                                            ? context.l10n.noOrdersYet
                                            : context.l10n.noOrdersForStatus(_localizedFilterLabel(_selectedFilter)),
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.text(context),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        context.l10n.exploreFurnitureMessage,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: AppTheme.subtext(context),
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      if (widget.onStartShopping != null)
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.borderColor(context),
                                            foregroundColor: AppTheme.onAccent(context),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 24,
                                              vertical: 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                          icon: const Icon(Icons.shopping_bag_outlined),
                                          label: Text(
                                            context.l10n.startShopping,
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          onPressed: widget.onStartShopping,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredOrders.length,
                              itemBuilder: (context, index) {
                                final o = _filteredOrders[index];
                                final String orderNum = o['order_number'] ?? 'Order #${o['id']}';
                                final double totalAmount =
                                    (o['total_amount'] as num?)?.toDouble() ?? 0.0;
                                final String status = o['status']?.toString() ?? 'pending';
                                final String createdAtStr = o['created_at'] ?? '';
                                final List items = (o['order_items'] as List?) ?? (o['items'] as List?) ?? [];
                                final bool unseen = _hasOrderUnseen(o);

                                DateTime? dateTime;
                                if (createdAtStr.isNotEmpty) {
                                  dateTime = parseBackendDateTime(createdAtStr);
                                }
                                final formattedDate = dateTime != null
                                    ? DateFormat.yMMMd(Localizations.localeOf(context).toString())
                                        .add_jm()
                                        .format(dateTime)
                                    : createdAtStr;

                                final statusColor = _getStatusColor(status);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.card(context),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: unseen
                                          ? AppTheme.borderColor(context)
                                          : AppTheme.border(context),
                                      width: unseen ? 1.5 : 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.04),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => OrderTrackingScreen(
                                            orderId: (o['id'] as num).toInt(),
                                          ),
                                        ),
                                      );
                                      _loadOrders();
                                      if (mounted) {
                                        Provider.of<BadgeProvider>(context, listen: false)
                                            .refreshBadges();
                                      }
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Order Number & Status Pill
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Row(
                                                  children: [
                                                    Text(
                                                      orderNum,
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16,
                                                        color: AppTheme.text(context),
                                                      ),
                                                    ),
                                                    if ((o['order_type'] ?? '').toString() == 'gift') ...[
                                                      const SizedBox(width: 8),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: AppTheme.borderColor(context),
                                                          borderRadius: BorderRadius.circular(6),
                                                        ),
                                                        child: Text(
                                                          context.l10n.freeGift,
                                                          style: TextStyle(color: AppTheme.onAccent(context), fontSize: 9, fontWeight: FontWeight.bold),
                                                        ),
                                                      ),
                                                    ],
                                                    if (unseen) ...[
                                                      const SizedBox(width: 8),
                                                      const RedDot(size: 8),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: statusColor.withOpacity(0.15),
                                                  borderRadius: BorderRadius.circular(12),
                                                  border: Border.all(color: statusColor, width: 1),
                                                ),
                                                child: Text(
                                                  getLocalizedOrderStatus(status, context),
                                                  style: TextStyle(
                                                    color: statusColor,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            formattedDate,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.subtext(context),
                                            ),
                                          ),
                                          if (items.isNotEmpty) ...[
                                            const SizedBox(height: 10),
                                            const Divider(height: 1, thickness: 0.5),
                                            const SizedBox(height: 10),
                                            Text(
                                              context.l10n.orderItemsCompact(
                                                items.length,
                                                items.map((item) {
                                                  final product = item['products'];
                                                  final rawName = item['name'] ?? item['product_name'] ?? (product is Map ? product['name'] : null) ?? context.l10n.unknownProduct;
                                                  final localized = getLocalizedProductName({
                                                    'name': rawName,
                                                    'name_ms': item['name_ms'] ?? (product is Map ? product['name_ms'] : null),
                                                    'name_zh': item['name_zh'] ?? (product is Map ? product['name_zh'] : null),
                                                  }, context);
                                                  return localized.isEmpty ? context.l10n.unknownProduct : localized;
                                                }).join(', '),
                                              ),
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: AppTheme.text(context).withOpacity(0.9),
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                context.l10n.orderAmountCompact(totalAmount.toStringAsFixed(2)),
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                  color: AppTheme.borderColor(context),
                                                ),
                                              ),
                                              Row(
                                                children: [
                                                  Text(
                                                    context.l10n.orderDetailsShort,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppTheme.borderColor(context),
                                                    ),
                                                  ),
                                                  SizedBox(width: 4),
                                                  Icon(
                                                    Icons.chevron_right,
                                                    size: 18,
                                                    color: AppTheme.borderColor(context),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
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
