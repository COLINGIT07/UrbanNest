import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/l10n_extension.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/theme_service.dart';
import '../services/address_service.dart';
import '../services/rewards_service.dart';
import '../services/notification_service.dart';
import '../services/wallet_service.dart';
import '../services/badge_provider.dart';
import '../services/cart_provider.dart';
import '../services/locale_provider.dart';
import '../theme/app_palettes.dart';
import '../widgets/badge_widgets.dart';
import '../widgets/address_form_sheet.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';
import '../utils/validators.dart';
import '../utils/l10n_helpers.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'register_screen.dart';
import 'order_tracking_screen.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';
import 'messages_screen.dart';
import 'contact_support_screen.dart';
import 'rewards_screen.dart';
import '../paypal_checkout.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthService>(context, listen: false);
      if (auth.isLoggedIn) {
        Provider.of<RewardsService>(context, listen: false).fetchRewards(auth.userId);
        Provider.of<NotificationService>(context, listen: false).fetchNotifications(auth.userId);
        Provider.of<WalletService>(context, listen: false).refreshWallet();
        Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final user = auth.user;

    // Perfectly Centered Guest / Sign-In Required Screen
    if (!auth.isLoggedIn) {
      return Scaffold(
        backgroundColor: AppTheme.bg(context),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundColor: AppTheme.borderColor(context).withOpacity(0.2),
                  child: Icon(Icons.person_outline, size: 45, color: AppTheme.borderColor(context)),
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n.welcomeGuest,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.guestLoginPrompt,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.subtext(context), height: 1.5, fontSize: 14),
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
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                    },
                    child: Text(context.l10n.signIn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.borderColor(context)),
                      foregroundColor: AppTheme.borderColor(context),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
                    },
                    child: Text(context.l10n.registerAccount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 10),
              CircleAvatar(
                radius: 45,
                backgroundColor: AppTheme.borderColor(context).withOpacity(0.2),
                child: Text(
                  (user?['name'] ?? 'U')[0].toUpperCase(),
                  style: TextStyle(fontSize: 36, color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                user?['name'] ?? 'Valued Member',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
              ),
              SizedBox(height: 4),
              Text(user?['email'] ?? '', style: TextStyle(color: AppTheme.subtext(context), fontSize: 14)),
              const SizedBox(height: 24),

              // Balance & Top Up Card
              Consumer<WalletService>(
                builder: (context, walletService, _) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.card(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3), width: 1.5),
                      boxShadow: [
                        BoxShadow(color: AppTheme.borderColor(context).withOpacity(0.08), blurRadius: 10, spreadRadius: 1),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [AppTheme.borderColor(context), AppTheme.borderColor(context).withOpacity(0.6)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(color: AppTheme.borderColor(context).withOpacity(0.3), blurRadius: 8, spreadRadius: 1),
                                ],
                              ),
                              child: Center(
                                child: Icon(Icons.account_balance_wallet_rounded, color: AppTheme.onAccent(context), size: 28),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        context.l10n.urbanNestWallet,
                                        style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  if (walletService.isLoading && walletService.balance == 0.0)
                                    SizedBox(
                                      height: 28,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(color: AppTheme.borderColor(context), strokeWidth: 2),
                                        ),
                                      ),
                                    )
                                  else
                                    Row(
                                      children: [
                                        Text('RM', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 16, fontWeight: FontWeight.bold)),
                                        const SizedBox(width: 6),
                                        Text(
                                          walletService.balance.toStringAsFixed(2),
                                          style: TextStyle(color: AppTheme.text(context), fontSize: 24, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.borderColor(context),
                              side: BorderSide(color: AppTheme.borderColor(context)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.add_card_rounded, size: 18),
                            label: Text(context.l10n.topUpViaPaypal, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            onPressed: () async {
                              final result = await Navigator.push<Map<String, dynamic>>(
                                context,
                                MaterialPageRoute(builder: (_) => const TopUpScreen()),
                              );
                              if (result != null && result['paid'] == true) {
                                final double amount = (result['amount'] as num?)?.toDouble() ?? 0.0;
                                final String? refId = result['tx_id']?.toString();
                                final applyRes = await walletService.walletApply(
                                  amount: amount,
                                  type: 'topup',
                                  description: 'PayPal top-up',
                                  reference: refId,
                                );
                                if (context.mounted) {
                                  if (applyRes['success'] == true) {
                                    TopToast.show(
                                      context,
                                      context.l10n.topUpSuccess(amount.toStringAsFixed(2)),
                                      type: ToastType.success,
                                    );
                                  } else {
                                    TopToast.show(
                                      context,
                                      applyRes['message'] ?? context.l10n.topUpFailed,
                                      type: ToastType.error,
                                    );
                                  }
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Menu Cards
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Column(
                  children: [
                    _menuItem(Icons.person_outline, context.l10n.editProfileAndSecurity, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                    }),
                    _divider(),
                    Consumer<BadgeProvider>(
                      builder: (context, badgeProvider, _) {
                        return _menuItem(
                          Icons.card_giftcard_rounded,
                          context.l10n.rewardsAndTiers,
                          () async {
                            final auth = Provider.of<AuthService>(context, listen: false);
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => const RewardsScreen()));
                            if (auth.isLoggedIn) {
                              Provider.of<RewardsService>(context, listen: false).fetchRewards(auth.userId);
                              badgeProvider.refreshBadges();
                            }
                          },
                          hasRedDot: badgeProvider.hasUnclaimedRewards,
                        );
                      },
                    ),
                    _divider(),
                    _menuItem(Icons.favorite_border, context.l10n.wishlist, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const WishlistScreen()));
                    }),
                    _divider(),
                    _menuItem(Icons.location_on_outlined, context.l10n.deliveryAddresses, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressScreen()));
                    }),
                    _divider(),
                    Consumer<BadgeProvider>(
                      builder: (context, badgeProvider, _) {
                        return _menuItem(
                          Icons.notifications_outlined,
                          context.l10n.notifications,
                          () async {
                            final auth = Provider.of<AuthService>(context, listen: false);
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                            if (auth.isLoggedIn) {
                              badgeProvider.refreshBadges();
                            }
                          },
                          hasRedDot: badgeProvider.hasUnreadNotifications,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Container(
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Column(
                  children: [
                    _menuItem(Icons.help_outline, context.l10n.helpAndSupport, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()));
                    }),
                    _divider(),
                    _menuItem(Icons.settings_outlined, context.l10n.settings, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Container(
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).colorScheme.error.withOpacity(0.3)),
                ),
                child: _menuItem(Icons.logout, context.l10n.logout, () async {
                  Provider.of<BadgeProvider>(context, listen: false).clear();
                  Provider.of<RewardsService>(context, listen: false).clear();
                  await AuthService.confirmAndLogout(context);
                }, isDestructive: true),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(IconData icon, String title, VoidCallback onTap, {bool isDestructive = false, bool hasRedDot = false}) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, color: isDestructive ? Theme.of(context).colorScheme.error : AppTheme.borderColor(context)),
            if (hasRedDot)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.card(context), width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        title: Text(title, style: TextStyle(color: isDestructive ? Theme.of(context).colorScheme.error : AppTheme.text(context), fontWeight: FontWeight.w600)),
        trailing: Icon(Icons.chevron_right, color: AppTheme.subtext(context)),
        onTap: onTap,
      ),
    );
  }

  Widget _divider() {
    return Divider(height: 1, color: AppTheme.borderColor(context), indent: 16, endIndent: 16);
  }
}

// ============================================================================
// TOP UP FULL PAGE SCREEN (PayPal Developer Integration)
// ============================================================================
class TopUpScreen extends StatefulWidget {
  const TopUpScreen({super.key});

  @override
  State<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends State<TopUpScreen> {
  double selectedAmount = 50.0;
  final TextEditingController _customAmountCtrl = TextEditingController(text: '50.00');
  bool _isProcessing = false;

  @override
  void dispose() {
    _customAmountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final bool isValidAmount = selectedAmount >= 10.0 && selectedAmount <= 5000.0;

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(context.l10n.urbanNestBalanceTopUp, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.enterPreferredAmount, style: TextStyle(color: AppTheme.text(context), fontSize: 16, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(context.l10n.topUpAmountLimit('10.00', '5,000.00'), style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                    const SizedBox(height: 16),

                    // Preset amounts
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [50.0, 100.0, 500.0, 1000.0, 3000.0, 5000.0].map((amt) {
                        final isSel = selectedAmount == amt;
                        return GestureDetector(
                          onTap: _isProcessing ? null : () {
                            setState(() {
                              selectedAmount = amt;
                              _customAmountCtrl.text = amt.toStringAsFixed(2);
                            });
                          },
                          child: Container(
                            width: (MediaQuery.of(context).size.width - 60) / 3,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSel ? AppTheme.borderColor(context) : AppTheme.card(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: isSel ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.3), width: 1.5),
                            ),
                            child: Text(
                              '${amt.toInt()}',
                              style: TextStyle(
                                color: isSel ? AppTheme.onAccent(context) : AppTheme.text(context),
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Custom Amount Field
                    TextField(
                      controller: _customAmountCtrl,
                      enabled: !_isProcessing,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (val) {
                        final parsed = double.tryParse(val);
                        if (parsed != null) {
                          setState(() => selectedAmount = parsed);
                        }
                      },
                      style: TextStyle(color: AppTheme.text(context), fontSize: 18, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        prefixText: 'RM  ',
                        prefixStyle: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 18),
                        filled: true,
                        fillColor: AppTheme.card(context),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 2)),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Payment Method
                    Text(context.l10n.paymentMethod, style: TextStyle(color: AppTheme.text(context), fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.card(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4), width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.payment_rounded, color: Colors.blueAccent, size: 26),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('PayPal', style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 15)),
                                SizedBox(height: 2),
                                Text(context.l10n.paySecurelyPaypal, style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                              ],
                            ),
                          ),
                          Icon(Icons.check_circle_rounded, color: AppTheme.borderColor(context), size: 22),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Sticky Bar
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.card(context),
                border: Border(top: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.2))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.l10n.totalTopUpAmount, style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                        SizedBox(height: 2),
                        Text('RM ${selectedAmount.toStringAsFixed(2)}', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 22, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.borderColor(context),
                      foregroundColor: AppTheme.onAccent(context),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: (_isProcessing || !isValidAmount)
                        ? null
                        : () async {
                            setState(() => _isProcessing = true);
                            try {
                              final res = await Navigator.push<dynamic>(
                                context,
                                MaterialPageRoute(builder: (_) => PayPalCheckout(amount: selectedAmount)),
                              );
                              if (res != null && (res == true || (res is Map && res['paid'] == true))) {
                                final String? txId = res is Map ? res['tx_id']?.toString() : null;
                                if (context.mounted) {
                                  Navigator.pop(context, {
                                    'paid': true,
                                    'amount': selectedAmount,
                                    'tx_id': txId ?? 'paypal_${DateTime.now().millisecondsSinceEpoch}',
                                  });
                                }
                              } else {
                                if (context.mounted) {
                                  TopToast.show(context, context.l10n.paymentCancelledFailed, type: ToastType.error);
                                }
                              }
                            } finally {
                              if (mounted) setState(() => _isProcessing = false);
                            }
                          },
                    child: _isProcessing
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                        : Text(context.l10n.topUpNow, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 1. My Orders Screen
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  List orders = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    final list = await api.getOrders(auth.userId);
    setState(() {
      orders = list;
      loading = false;
    });
  }

  Color _getStatusColor(String? status) {
    if (status == null) return Colors.grey;
    final s = status.toLowerCase();
    if (s == 'cancelled' || s == 'rejected' || s == 'suspended') return Theme.of(context).colorScheme.error; // Red
    if (s == 'delivered' || s == 'completed' || s == 'confirmed') return Colors.greenAccent; // Green
    if (s == 'pending') return Colors.amber; // Yellow / Amber
    if (s == 'processing' || s == 'shipped') return Colors.blueAccent; // Blue
    return Colors.grey;
  }

  Widget _statusPill(String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.6),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(context.l10n.myOrders, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : orders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 70, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(context.l10n.noOrdersYet, style: TextStyle(color: AppTheme.subtext(context), fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (_, i) {
                    final o = orders[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.card(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(o['order_number'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.text(context), fontSize: 16)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${context.l10n.total}: RM ${(o['total_amount'] as num?)?.toStringAsFixed(2) ?? '0.00'}', style: TextStyle(color: AppTheme.subtext(context))),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _statusPill(o['status']?.toString() ?? 'pending'),
                            SizedBox(width: 8),
                            Icon(Icons.chevron_right, color: AppTheme.borderColor(context)),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => OrderTrackingScreen(orderId: o['id']),
                          ));
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

// 2. Wishlist Screen
class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  List wishlistItems = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadWishlist();
  }

  Future<void> _loadWishlist() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);

    if (!auth.isLoggedIn) {
      setState(() {
        wishlistItems = [];
        loading = false;
      });
      return;
    }

    setState(() => loading = true);
    try {
      final res = await api.getWishlist(auth.userId);
      setState(() {
        wishlistItems = res;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
    }
  }

  Future<void> _addToCart(Map p) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    if (!auth.isLoggedIn) return;

    final productId = (p['id'] as num).toInt();
    final res = await api.addToCart(auth.userId, productId);
    if (!mounted) return;
    if (res['success'] == true) {
      await cartProvider.fetchCart(auth.userId);
      if (mounted) {
        TopToast.show(context, 'Added to cart!', type: ToastType.success);
      }
    } else {
      TopToast.show(context, res['message'] ?? 'Failed to add to cart', type: ToastType.error);
    }
  }

  Future<void> _removeItem(int wishlistId, int productId) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);

    try {
      await api.toggleWishlist(auth.userId, productId);
    } catch (_) {
      try {
        await Supabase.instance.client.from('wishlist').delete().eq('id', wishlistId);
      } catch (_) {}
    }
    if (!mounted) return;
    TopToast.show(context, context.l10n.removedFromWishlist, type: ToastType.info);
    _loadWishlist();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        title: Text(context.l10n.myWishlist, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Consumer<BadgeProvider>(
            builder: (context, badgeProvider, _) => IconButton(
              tooltip: context.l10n.shoppingCart,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                );
              },
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(Icons.shopping_cart_outlined, color: AppTheme.borderColor(context)),
                  if (badgeProvider.hasCartItems)
                    Positioned(
                      right: -6,
                      top: -4,
                      child: CountBadge(count: badgeProvider.cartCount),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: !auth.isLoggedIn
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 70, color: AppTheme.borderColor(context)),
                  SizedBox(height: 16),
                  Text(context.l10n.pleaseLoginWishlist, style: TextStyle(color: AppTheme.text(context), fontSize: 16)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.borderColor(context),
                      foregroundColor: AppTheme.onAccent(context),
                    ),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())).then((_) => _loadWishlist());
                    },
                    child: Text(context.l10n.loginNow, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            )
          : loading
              ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
              : wishlistItems.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.favorite_border, size: 70, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(context.l10n.yourWishlistIsEmpty, style: TextStyle(color: AppTheme.subtext(context), fontSize: 16)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: wishlistItems.length,
                      itemBuilder: (_, i) {
                        final item = wishlistItems[i];
                        final p = item['products'] ?? {};
                        final int pId = (p['id'] as num?)?.toInt() ?? (item['product_id'] as num).toInt();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: buildProductImage(p['image'], width: 60, height: 60),
                            ),
                            title: Text(
                              getLocalizedProductName(p, context).isEmpty ? 'Product' : getLocalizedProductName(p, context),
                              style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.text(context), fontSize: 15),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  p['is_reward_gift'] == true || ((p['price'] as num?)?.toDouble() ?? 0) <= 0
                                      ? context.l10n.freeGift
                                      : 'RM ${p['price']}',
                                  style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                TextButton.icon(
                                  onPressed: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: pId)),
                                    );
                                    _loadWishlist();
                                  },
                                  icon: const Icon(Icons.open_in_new, size: 13),
                                  label: Text(context.l10n.viewDetails),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(0, 26),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                    foregroundColor: AppTheme.borderColor(context),
                                    textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (p['is_reward_gift'] != true && ((p['price'] as num?)?.toDouble() ?? 0) > 0)
                                  IconButton(
                                    icon: Icon(Icons.shopping_bag_outlined, color: AppTheme.borderColor(context)),
                                    tooltip: 'Add to Cart',
                                    onPressed: () => _addToCart(p),
                                  ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                                  tooltip: 'Remove from Wishlist',
                                  onPressed: () => _removeItem(item['id'], pId),
                                ),
                              ],
                            ),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: pId)),
                              );
                              _loadWishlist();
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}

// 3. Addresses Screen
class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AddressService>(context, listen: false).fetchAddresses();
    });
  }

  Future<void> _confirmDelete(BuildContext context, AddressService addressService, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(ctx),
        title: Text(context.l10n.deleteAddress, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        content: Text(context.l10n.deleteAddressConfirm, style: TextStyle(color: AppTheme.text(ctx))),
        actions: [
          TextButton(
            child: Text(context.l10n.cancel, style: const TextStyle(color: Colors.grey)),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error, foregroundColor: Colors.white),
            child: Text(context.l10n.delete),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final res = await addressService.deleteAddress(id);
      if (context.mounted) {
        if (res['success'] == true) {
          TopToast.show(context, 'Address deleted', type: ToastType.success);
        } else {
          TopToast.show(context, res['message'] ?? 'Failed to delete address', type: ToastType.error);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AddressService>(
      builder: (context, addressService, child) {
        final addresses = addressService.addresses;
        final loading = addressService.isLoading;
        final reachesMax = addresses.length >= 3;

        return Scaffold(
          backgroundColor: AppTheme.bg(context),
          appBar: AppBar(
            backgroundColor: AppTheme.bg(context),
            title: Text(context.l10n.deliveryAddresses, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
            leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
            actions: [
              IconButton(
                icon: Icon(
                  Icons.add_circle_outline,
                  color: reachesMax ? Colors.grey : AppTheme.borderColor(context),
                ),
                tooltip: reachesMax ? 'Maximum 3 addresses reached' : context.l10n.addAddress,
                onPressed: reachesMax
                    ? () {
                        TopToast.show(context, 'Maximum 3 addresses reached', type: ToastType.warning);
                      }
                    : () => AddressFormSheet.show(context),
              ),
            ],
          ),
          body: loading && addresses.isEmpty
              ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
              : addresses.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.location_off_outlined, size: 60, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('No shipping addresses saved', style: TextStyle(color: AppTheme.subtext(context), fontSize: 15)),
                          SizedBox(height: 20),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.borderColor(context), foregroundColor: AppTheme.onAccent(context)),
                            icon: const Icon(Icons.add),
                            label: Text(context.l10n.addAddress, style: const TextStyle(fontWeight: FontWeight.bold)),
                            onPressed: () => AddressFormSheet.show(context),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: addresses.length,
                      itemBuilder: (_, i) {
                        final addr = addresses[i];
                        final isDefault = addr['is_default'] == true;
                        final labelStr = addr['label']?.toString();
                        final addressLineStr = addr['address_line'] ?? addr['street'] ?? '';
                        final postcodeStr = addr['postcode'] ?? '';
                        final addrId = addr['id'].toString();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDefault ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.3),
                              width: isDefault ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.location_on_outlined, color: AppTheme.borderColor(context), size: 24),
                                  const SizedBox(width: 8),
                                  if (labelStr != null && labelStr.isNotEmpty) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.borderColor(context).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.5)),
                                      ),
                                      child: Text(
                                        labelStr.toUpperCase(),
                                        style: TextStyle(
                                          color: AppTheme.borderColor(context),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  if (isDefault)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppTheme.borderColor(context),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        context.l10n.mainAddress,
                                        style: const TextStyle(
                                          color: Colors.black,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  else
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(color: AppTheme.borderColor(context), width: 1),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () async {
                                        final res = await addressService.setDefault(addrId);
                                        if (context.mounted) {
                                          if (res['success'] == true) {
                                            TopToast.show(context, 'Set as main address', type: ToastType.success);
                                          } else {
                                            TopToast.show(context, res['message'] ?? 'Failed', type: ToastType.error);
                                          }
                                        }
                                      },
                                      child: Text(
                                        context.l10n.setAsMain,
                                        style: TextStyle(color: AppTheme.borderColor(context), fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  Spacer(),
                                  IconButton(
                                    icon: Icon(Icons.edit_outlined, color: AppTheme.borderColor(context), size: 20),
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.all(4),
                                    onPressed: () => AddressFormSheet.show(context, editItem: addr),
                                  ),
                                  SizedBox(width: 8),
                                  IconButton(
                                    icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error, size: 20),
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.all(4),
                                    onPressed: () => _confirmDelete(context, addressService, addrId),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if ((addr['recipient_name'] ?? '').toString().isNotEmpty)
                                Text(
                                  '${addr['recipient_name']}  ·  ${addr['phone'] ?? ''}',
                                  style: TextStyle(color: AppTheme.subtext(context), fontSize: 13),
                                ),
                              Text(
                                addressLineStr,
                                style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${[addr['city'], addr['state'], postcodeStr].where((part) => part != null && part.toString().trim().isNotEmpty).join(', ')}',
                                style: TextStyle(color: AppTheme.subtext(context), fontSize: 13),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        );
      },
    );
  }
}

// 5. Help & Support Screen
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(context.l10n.helpAndSupport, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.helpAndSupport, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
            SizedBox(height: 8),
            Text('Contact our customer support team or chat directly with our admin.', style: TextStyle(color: AppTheme.subtext(context))),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.card(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
              ),
              child: ListTile(
                leading: Icon(Icons.chat, color: AppTheme.borderColor(context)),
                title: Text(context.l10n.liveChatSupport, style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold)),
                subtitle: Text('Available 9am - 6pm', style: TextStyle(color: AppTheme.subtext(context))),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const MessagesScreen()));
                },
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.card(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
              ),
              child: ListTile(
                leading: Icon(Icons.email, color: AppTheme.borderColor(context)),
                title: Text(context.l10n.emailSupport, style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold)),
                subtitle: Text(context.l10n.repliesWithin1Day, style: TextStyle(color: AppTheme.subtext(context))),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactSupportScreen()));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 6. Settings Screen
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showPolicyDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text(title, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Text(
            content,
            style: TextStyle(color: AppTheme.text(context), height: 1.5, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.close, style: TextStyle(color: AppTheme.borderColor(context))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final palette = themeProvider.palette;

    String localizedThemeName(String name) => switch (name) {
          'Classic Gold' => context.l10n.classicGold,
          'Emerald Night' => context.l10n.emeraldNight,
          'Ocean Blue' => context.l10n.oceanBlue,
          'Rose Plum' => context.l10n.rosePlum,
          'Terracotta' => context.l10n.terracotta,
          'Forest' => context.l10n.forest,
          'Ocean Light' => context.l10n.oceanLight,
          _ => name,
        };

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        title: Text(context.l10n.settings, style: TextStyle(color: palette.accent, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: palette.accent),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SwitchListTile(
            title: Text(context.l10n.pushNotifications, style: TextStyle(color: palette.textPrimary, fontWeight: FontWeight.w600)),
            subtitle: Text(context.l10n.pushNotificationsSub, style: TextStyle(color: palette.textMuted, fontSize: 12)),
            value: themeProvider.pushNotifications,
            activeColor: palette.accent,
            onChanged: (val) {
              themeProvider.togglePushNotifications(val);
              TopToast.show(
                context,
                val ? context.l10n.notificationsEnabled : context.l10n.notificationsDisabled,
                type: ToastType.info,
              );
            },
          ),
          Divider(color: palette.border.withOpacity(0.35)),
          Consumer<LocaleProvider>(
            builder: (context, localeProvider, _) {
              String langName = context.l10n.english;
              if (localeProvider.locale.languageCode == 'zh') {
                langName = context.l10n.chinese;
              } else if (localeProvider.locale.languageCode == 'ms') {
                langName = context.l10n.malay;
              }

              return ListTile(
                leading: Icon(Icons.language, color: palette.accent),
                title: Text(
                  context.l10n.appLanguage,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(langName, style: TextStyle(color: palette.textMuted, fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: palette.surface,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (ctx) {
                      return Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.selectLanguage,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: palette.accent,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ListTile(
                              leading: Icon(Icons.language, color: palette.accent),
                              title: Text(context.l10n.english, style: TextStyle(color: palette.textPrimary)),
                              trailing: localeProvider.locale.languageCode == 'en'
                                  ? Icon(Icons.check, color: palette.accent)
                                  : null,
                              onTap: () {
                                localeProvider.setLocale(const Locale('en'));
                                Navigator.pop(ctx);
                              },
                            ),
                            ListTile(
                              leading: Icon(Icons.language, color: palette.accent),
                              title: Text(context.l10n.chinese, style: TextStyle(color: palette.textPrimary)),
                              trailing: localeProvider.locale.languageCode == 'zh'
                                  ? Icon(Icons.check, color: palette.accent)
                                  : null,
                              onTap: () {
                                localeProvider.setLocale(const Locale('zh'));
                                Navigator.pop(ctx);
                              },
                            ),
                            ListTile(
                              leading: Icon(Icons.language, color: palette.accent),
                              title: Text(context.l10n.malay, style: TextStyle(color: palette.textPrimary)),
                              trailing: localeProvider.locale.languageCode == 'ms'
                                  ? Icon(Icons.check, color: palette.accent)
                                  : null,
                              onTap: () {
                                localeProvider.setLocale(const Locale('ms'));
                                Navigator.pop(ctx);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
          Divider(color: palette.border.withOpacity(0.35)),
          ListTile(
            leading: Icon(Icons.palette_outlined, color: palette.accent),
            title: Text(
              context.l10n.theme,
              style: TextStyle(
                color: palette.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(localizedThemeName(palette.name), style: TextStyle(color: palette.textMuted, fontSize: 12)),
            trailing: Icon(Icons.chevron_right, color: palette.textMuted),
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: palette.surface,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (ctx) {
                  return DraggableScrollableSheet(
                    initialChildSize: 0.7,
                    minChildSize: 0.5,
                    maxChildSize: 0.9,
                    expand: false,
                    builder: (_, scrollController) {
                      return ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.all(20),
                        children: [
                          Text(
                            context.l10n.colorTheme,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: palette.accent,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(context.l10n.darkThemes, style: TextStyle(color: palette.textMuted, fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 8),
                          ...AppPalettes.darkPalettes.map((p) {
                            final isSelected = palette.name == p.name;
                            return ListTile(
                              leading: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: p.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.border, width: 2),
                                ),
                              ),
                              title: Text(localizedThemeName(p.name), style: TextStyle(color: palette.textPrimary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                              trailing: isSelected ? Icon(Icons.check_circle, color: palette.accent) : null,
                              onTap: () {
                                themeProvider.setPalette(p);
                                Navigator.pop(ctx);
                              },
                            );
                          }),
                          const SizedBox(height: 20),
                          Text(context.l10n.lightThemes, style: TextStyle(color: palette.textMuted, fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 8),
                          ...AppPalettes.lightPalettes.map((p) {
                            final isSelected = palette.name == p.name;
                            return ListTile(
                              leading: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: p.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.border, width: 2),
                                ),
                              ),
                              title: Text(localizedThemeName(p.name), style: TextStyle(color: palette.textPrimary, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                              trailing: isSelected ? Icon(Icons.check_circle, color: palette.accent) : null,
                              onTap: () {
                                themeProvider.setPalette(p);
                                Navigator.pop(ctx);
                              },
                            );
                          }),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
          const Divider(color: Colors.white10),
          ListTile(
            title: Text(context.l10n.privacyPolicy, style: TextStyle(color: themeProvider.isDarkMode ? Colors.white : Colors.black, fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () {
              _showPolicyDialog(
                context,
                context.l10n.privacyPolicy,
                '${context.l10n.privacyPolicyTitle}\n\n${context.l10n.privacyPolicyContent}',
              );
            },
          ),
          const Divider(color: Colors.white10),
          ListTile(
            title: Text(context.l10n.termsAndConditions, style: TextStyle(color: themeProvider.isDarkMode ? Colors.white : Colors.black, fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () {
              _showPolicyDialog(
                context,
                context.l10n.termsAndConditions,
                '${context.l10n.termsOfServiceTitle}\n\n${context.l10n.termsContent}',
              );
            },
          ),
        ],
      ),
    );
  }
}

// 7. Edit Profile & Security Screen
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool saving = false;

  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthService>(context, listen: false);
    _nameCtrl.text = auth.user?['name'] ?? '';
    _phoneCtrl.text = AppValidators.normalizeMalaysiaPhone(auth.user?['phone']?.toString());
    _emailCtrl.text = auth.user?['email'] ?? '';
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _startResetCooldown() {
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _saveProfile() async {
    setState(() => saving = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    try {
      final newName = _nameCtrl.text.trim();
      final newPhone = _phoneCtrl.text.trim();

      if (!AppValidators.isValidMalaysiaPhone(newPhone)) {
        TopToast.show(context, context.l10n.malaysiaPhoneInvalid, type: ToastType.warning);
        setState(() => saving = false);
        return;
      }
      if (newName.isEmpty) {
        TopToast.show(context, 'Name cannot be empty', type: ToastType.warning);
        setState(() => saving = false);
        return;
      }

      // ONLY UPDATE name and phone for the current user ID - NEVER edit email or create new rows
      await Supabase.instance.client.from('users').update({
        'name': newName,
        'phone': '+60$newPhone',
      }).eq('id', auth.userId);

      await auth.loadUser();

      if (!mounted) return;
      TopToast.show(context, 'Profile updated successfully!', type: ToastType.success);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('23505') || errStr.contains('unique') || errStr.contains('already exists')) {
        TopToast.show(context, 'Username/Name is already taken. Please choose another.', type: ToastType.error);
      } else {
        TopToast.show(context, 'Failed to update profile: $e', type: ToastType.error);
      }
    } finally {
      setState(() => saving = false);
    }
  }

  Future<void> _sendPasswordResetEmail() async {
    if (_cooldownSeconds > 0) return;
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      TopToast.show(context, 'Please enter a valid email address', type: ToastType.warning);
      return;
    }

    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        email,
        redirectTo: 'io.urbannest.app://reset-password',
      );
      _startResetCooldown();
      if (!mounted) return;
      TopToast.show(
        context,
        'Reset link sent to $email. Open it on this phone.',
        type: ToastType.success,
      );
    } catch (e) {
      if (!mounted) return;
      TopToast.show(context, 'Failed to send password reset email: $e', type: ToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(context.l10n.editProfileAndSecurity, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.personalInformation, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 12),

            TextField(
              controller: _nameCtrl,
              style: TextStyle(color: AppTheme.text(context)),
              decoration: InputDecoration(
                labelText: context.l10n.fullName,
                labelStyle: TextStyle(color: AppTheme.subtext(context), fontSize: 12),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.5))),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              style: TextStyle(color: AppTheme.text(context)),
              decoration: InputDecoration(
                labelText: context.l10n.phoneNumber,
                labelStyle: TextStyle(color: AppTheme.subtext(context), fontSize: 12),
                prefixText: '+60 ',
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.5))),
              ),
            ),
            const SizedBox(height: 16),

            // Read-Only Email Field (Cannot be changed)
            TextField(
              controller: _emailCtrl,
              enabled: false,
              readOnly: true,
              style: TextStyle(color: Colors.grey[400]),
              decoration: InputDecoration(
                labelText: '${context.l10n.email} (${context.l10n.personalInformation})',
                labelStyle: TextStyle(color: Colors.grey[500], fontSize: 12),
                filled: true,
                fillColor: AppTheme.card(context).withOpacity(0.4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))),
                disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))),
              ),
            ),
            SizedBox(height: 24),

            Text(context.l10n.security, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: _cooldownSeconds > 0 ? Colors.grey : AppTheme.borderColor(context)),
                  foregroundColor: _cooldownSeconds > 0 ? Colors.grey : AppTheme.borderColor(context),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.mark_email_read_outlined, size: 18),
                label: Text(
                  _cooldownSeconds > 0
                      ? '${context.l10n.sendPasswordResetEmail} (${_cooldownSeconds}s)'
                      : context.l10n.sendPasswordResetEmail,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: _cooldownSeconds > 0 ? null : _sendPasswordResetEmail,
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
                onPressed: saving ? null : _saveProfile,
                child: saving ? const CircularProgressIndicator(color: Colors.black) : Text(context.l10n.saveChanges, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Full Page Address Form Screen
class AddressFormScreen extends StatefulWidget {
  final Map<String, dynamic>? editItem;
  final Function(Map<String, dynamic>) onSave;

  const AddressFormScreen({super.key, this.editItem, required this.onSave});

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  late final TextEditingController streetCtrl;
  late final TextEditingController postcodeCtrl;

  @override
  void initState() {
    super.initState();
    streetCtrl = TextEditingController(text: widget.editItem?['street'] ?? '');
    postcodeCtrl = TextEditingController(text: widget.editItem?['postcode'] ?? '');
  }

  @override
  void dispose() {
    streetCtrl.dispose();
    postcodeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(widget.editItem == null ? context.l10n.addAddress : context.l10n.editAddress, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.deliveryAddresses,
              style: TextStyle(color: AppTheme.borderColor(context), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: streetCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: context.l10n.addressLine,
                labelStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: postcodeCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: context.l10n.postcode,
                labelStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: AppTheme.card(context),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.borderColor(context),
                foregroundColor: AppTheme.onAccent(context),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                if (streetCtrl.text.trim().isEmpty || postcodeCtrl.text.trim().isEmpty) {
                  TopToast.show(context, 'Please fill in all fields', type: ToastType.error);
                  return;
                }
                final addressData = {
                  'id': widget.editItem?['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
                  'street': streetCtrl.text.trim(),
                  'postcode': postcodeCtrl.text.trim(),
                };
                widget.onSave(addressData);
                Navigator.pop(context);
                TopToast.show(context, 'Address saved successfully!', type: ToastType.success);
              },
              child: const Text('Save Address', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}