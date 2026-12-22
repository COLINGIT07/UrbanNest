import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/l10n_extension.dart';
import '../models/voucher_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/theme_service.dart';
import '../services/address_service.dart';
import '../services/wallet_service.dart';
import '../services/badge_provider.dart';
import '../services/cart_provider.dart';
import '../utils/constants.dart';
import '../utils/l10n_helpers.dart';
import '../utils/top_toast.dart';
import 'login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../paypal_checkout.dart';
import '../widgets/checkout_sheet.dart';
import 'product_detail_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List cartItems = [];
  bool loading = true;
  bool _preparingCheckout = false;
  bool _processingOrder = false;
  double baseDeliveryFee = 50.0;
  String selectedPaymentMethod = 'Wallet Balance';

  // Selection state
  final Set<int> selectedCartIds = {};

  // Voucher state
  Map<String, dynamic>? appliedVoucher;
  final TextEditingController voucherCtrl = TextEditingController();
  List<String> usedVouchers = [];
  List<String> claimedVouchers = [];
  int userPurchasedItems = 0;

  bool _isRewardVoucher(String code) => VoucherModel.isTierRewardCode(code);

  int _getVoucherRequiredItems(String code) => VoucherModel.requiredPurchasedItems(code);

  // Available member vouchers list
  List<Map<String, dynamic>> availableVouchers = [];
  Future<List>? _emptyCartRecommendations;
  final ScrollController _recommendationsController = ScrollController();
  Timer? _recommendationsTimer;
  bool _recommendationsTouched = false;

  @override
  void initState() {
    super.initState();
    _loadCart();
    _recommendationsTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_recommendationsTouched && _recommendationsController.hasClients) {
        final position = _recommendationsController.position;
        if (position.maxScrollExtent <= 0) return;
        if (position.pixels >= position.maxScrollExtent - 2) {
          _recommendationsController.animateTo(
            0,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOut,
          );
        } else {
          _recommendationsController.animateTo(
            (position.pixels + 160).clamp(0, position.maxScrollExtent),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOut,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _recommendationsTimer?.cancel();
    _recommendationsController.dispose();
    voucherCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCart() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn) {
      setState(() {
        loading = false;
        cartItems = [];
        selectedCartIds.clear();
        usedVouchers = [];
        claimedVouchers = [];
        userPurchasedItems = 0;
      });
      return;
    }
    final api = Provider.of<ApiService>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    await cartProvider.fetchCart(auth.userId);
    final items = cartProvider.cartItems;
    final used = await api.getUsedVouchers(auth.userId);
    final claimed = await api.getClaimedRewards(auth.userId);
    final purchasedCount = await api.getUserPurchasedItemCount(auth.userId);

    final List<Map<String, dynamic>> loadedVouchers = [];

    // 1. Fetch active promo vouchers from Supabase database strictly
    try {
      final dbVouchers = await Supabase.instance.client
          .from('vouchers')
          .select()
          .eq('is_active', true);
      if (dbVouchers is List) {
        for (var v in dbVouchers) {
          final model = VoucherModel.fromMap(v);
          if (model.code.isNotEmpty && model.isActive) {
            loadedVouchers.add(model.toMap());
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching db vouchers in cart: $e');
    }

    final synchronizedVouchers = VoucherModel.withBuiltInOffers(loadedVouchers);

    setState(() {
      availableVouchers = synchronizedVouchers;
      cartItems = items;
      usedVouchers = used;
      claimedVouchers = claimed;
      userPurchasedItems = purchasedCount;
      loading = false;
      // Auto-select all items by default on initial load
      for (var item in items) {
        selectedCartIds.add(item['id']);
      }
    });

    // Re-validate applied voucher against new subtotal if needed
    _validateAppliedVoucher();
  }

  void _validateAppliedVoucher() {
    if (appliedVoucher == null) return;
    final model = VoucherModel.fromMap(appliedVoucher!);
    if (!model.isActive || selectedSubtotal < model.minSpend) {
      final code = model.code;
      setState(() {
        appliedVoucher = null;
      });
      if (mounted) {
        TopToast.show(
          context,
          '${context.l10n.voucherRemoved} · ${context.l10n.voucherMinimumSpend(model.minSpend.toStringAsFixed(2))}',
          type: ToastType.warning,
        );
      }
    }
  }

  // Selected subtotal calculation
  double get selectedSubtotal {
    double total = 0;
    for (var item in cartItems) {
      if (selectedCartIds.contains(item['id'])) {
        total += (item['price'] as num) * (item['quantity'] as num);
      }
    }
    return total;
  }

  // Active delivery fee
  double get effectiveDeliveryFee {
    if (selectedCartIds.isEmpty) return 0.0;
    if (appliedVoucher == null) return baseDeliveryFee;
    final model = VoucherModel.fromMap(appliedVoucher!);
    return model.calculateEffectiveDeliveryFee(baseDeliveryFee);
  }

  // Calculated voucher discount amount
  double get voucherDiscount {
    if (appliedVoucher == null || selectedCartIds.isEmpty) return 0.0;
    final model = VoucherModel.fromMap(appliedVoucher!);
    return model.calculateDiscount(selectedSubtotal, baseDeliveryFee);
  }

  double get finalTotal {
    if (selectedCartIds.isEmpty) return 0.0;
    double total = (selectedSubtotal + effectiveDeliveryFee) - voucherDiscount;
    return total < 0 ? 0.0 : total;
  }

  void _toggleSelectAll() {
    setState(() {
      if (selectedCartIds.length == cartItems.length) {
        selectedCartIds.clear();
      } else {
        selectedCartIds.clear();
        for (var item in cartItems) {
          selectedCartIds.add(item['id']);
        }
      }
    });
    _validateAppliedVoucher();
  }

  void _toggleSelectItem(int id) {
    setState(() {
      if (selectedCartIds.contains(id)) {
        selectedCartIds.remove(id);
      } else {
        selectedCartIds.add(id);
      }
    });
    _validateAppliedVoucher();
  }

  Future<void> _updateQuantity(Map item, int newQty) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    final res = await cartProvider.updateQuantity(
      userId: auth.userId,
      cartId: item['id'],
      newQuantity: newQty,
    );

    if (res['success'] == true) {
      setState(() {
        cartItems = cartProvider.cartItems;
      });
    } else if (mounted) {
      TopToast.show(context, res['message'] ?? 'Failed to update quantity', type: ToastType.error);
    }
    _validateAppliedVoucher();
  }

  void _applyVoucherCode(String code) {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      TopToast.show(context, context.l10n.enterVoucherCodePrompt, type: ToastType.warning);
      return;
    }

    if (usedVouchers.contains(cleanCode)) {
      TopToast.show(context, context.l10n.voucherAlreadyUsed, type: ToastType.error);
      return;
    }

    if (_isRewardVoucher(cleanCode) && !claimedVouchers.contains(cleanCode)) {
      TopToast.show(context, context.l10n.claimRewardBeforeUse, type: ToastType.error);
      return;
    }

    final reqItems = _getVoucherRequiredItems(cleanCode);
    if (userPurchasedItems < reqItems) {
      TopToast.show(
        context,
        context.l10n.voucherTierRequirement(reqItems, userPurchasedItems),
        type: ToastType.error,
        duration: const Duration(milliseconds: 3500),
      );
      return;
    }

    final matched = availableVouchers.firstWhere(
      (v) => (v['code'] as String).toUpperCase() == cleanCode,
      orElse: () => {},
    );

    if (matched.isEmpty) {
      TopToast.show(context, context.l10n.voucherInvalidWithCode(cleanCode), type: ToastType.error);
      return;
    }

    final model = VoucherModel.fromMap(matched);

    if (!model.isActive) {
      TopToast.show(context, context.l10n.voucherDisabledWithCode(cleanCode), type: ToastType.error);
      return;
    }

    final sub = selectedSubtotal;
    if (sub < model.minSpend) {
      final needed = model.minSpend - sub;
      TopToast.show(
        context,
        '${context.l10n.voucherMinimumSpend(model.minSpend.toStringAsFixed(2))} · ${context.l10n.needMoreToUnlock(needed.toStringAsFixed(2))}',
        type: ToastType.error,
        duration: const Duration(milliseconds: 3500),
      );
      return;
    }

    setState(() {
      appliedVoucher = model.toMap();
      voucherCtrl.text = cleanCode;
    });

    final discText = getLocalizedVoucherDiscountLabel(model.toMap(), context);

    TopToast.show(
      context,
      context.l10n.voucherAppliedToast(cleanCode, discText),
      type: ToastType.success,
    );
  }

  void _showVoucherBottomSheet({StateSetter? setCheckoutState}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bg(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final sub = selectedSubtotal;
            final validVouchers = availableVouchers.where((v) {
              final code = v['code'];
              if (usedVouchers.contains(code)) return false;
              if (_isRewardVoucher(code) && !claimedVouchers.contains(code)) return false;
              final reqItems = _getVoucherRequiredItems(code);
              return userPurchasedItems >= reqItems;
            }).toList();
            return Material(
              color: AppTheme.bg(ctx),
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.confirmation_number_outlined, color: AppTheme.borderColor(context), size: 24),
                          SizedBox(width: 10),
                          Text(context.l10n.memberVouchers, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: CheckoutColors.textSecondary(context)),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  Divider(color: CheckoutColors.dividerColor(context), height: 16),
                  const SizedBox(height: 8),

                  // Custom Voucher Code Input Box
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: voucherCtrl,
                          style: TextStyle(color: CheckoutColors.textWhite(context), fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            hintText: context.l10n.enterVoucherCode,
                            hintStyle: TextStyle(color: CheckoutColors.textSecondary(context), fontWeight: FontWeight.normal),
                            filled: true,
                            fillColor: CheckoutColors.cardBackground(context),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CheckoutColors.buttonBackground(context),
                          foregroundColor: CheckoutColors.buttonText(context),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _applyVoucherCode(voucherCtrl.text);
                          if (setCheckoutState != null) setCheckoutState(() {});
                        },
                        child: Text(context.l10n.apply, style: TextStyle(fontWeight: FontWeight.bold, color: CheckoutColors.buttonText(context))),
                      ),
                    ],
                  ),
                  SizedBox(height: 14),
                  Text(context.l10n.availableMemberRewards, style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),

                  // List of vouchers
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 250),
                    child: validVouchers.isEmpty
                        ? Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(context.l10n.noAvailableVouchers, style: TextStyle(color: AppTheme.subtext(context))),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: validVouchers.length,
                            itemBuilder: (_, i) {
                              final v = validVouchers[i];
                              final code = v['code'];
                              final minSpend = parseVoucherMinSpend(v);
                              final isEligible = sub >= minSpend;
                              final isApplied = appliedVoucher?['code'] == code;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: CheckoutColors.cardBackground(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppTheme.borderColor(context),
                                    width: isApplied ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: isEligible ? AppTheme.borderColor(context).withOpacity(0.15) : Colors.grey.withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        v['discount_type'] == 'free_shipping'
                      ? Icons.local_shipping_rounded
                      : (v['discount_type'] == 'service' ? Icons.handyman_outlined : Icons.discount_rounded),
                                        color: isEligible ? AppTheme.borderColor(context) : Colors.grey,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                code,
                                                style: TextStyle(color: CheckoutColors.textWhite(context), fontWeight: FontWeight.bold, fontSize: 16),
                                              ),
                                              const SizedBox(width: 8),
                                              if (isApplied)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.borderColor(context),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(context.l10n.applied, style: TextStyle(color: AppTheme.onAccent(context), fontWeight: FontWeight.bold, fontSize: 10)),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            getLocalizedVoucherDescription(v, context),
                                            style: TextStyle(color: CheckoutColors.textSecondary(context), fontSize: 12),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            isEligible
                                                ? (minSpend <= 0 ? context.l10n.voucherReadyToUse : context.l10n.voucherMinSpendMet(minSpend.toStringAsFixed(0)))
                                                : context.l10n.needMoreToUnlock((minSpend - sub).toStringAsFixed(2)),
                                            style: TextStyle(
                                              color: isEligible
                                                  ? CheckoutColors.successGreen(context)
                                                  : Color(0xFFEF5350),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor: isEligible ? AppTheme.borderColor(context) : Colors.grey,
                                      ),
                                      onPressed: () {
                                        Navigator.pop(context);
                                        if (isApplied) {
                                          setState(() => appliedVoucher = null);
                                          if (setCheckoutState != null) setCheckoutState(() {});
                                          TopToast.show(context, context.l10n.voucherRemoved, type: ToastType.info);
                                        } else {
                                          _applyVoucherCode(code);
                                          if (setCheckoutState != null) setCheckoutState(() {});
                                        }
                                      },
                                      child: Text(
                                        isApplied ? context.l10n.removeVoucher : context.l10n.selectVoucher,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isApplied ? Theme.of(context).colorScheme.error : (isEligible ? AppTheme.borderColor(context) : Colors.grey),
                                        ),
                                      ),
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

  void _showProcessingPage(String message) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: AppTheme.card(context),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  minHeight: 5,
                  color: AppTheme.borderColor(context),
                  backgroundColor: AppTheme.text(context).withOpacity(0.12),
                ),
                const SizedBox(height: 18),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _hideProcessingPage() {
    if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  void _showCheckoutBottomSheet() async {
    if (selectedCartIds.isEmpty) {
      TopToast.show(context, context.l10n.selectAtLeastOneCartItem, type: ToastType.warning);
      return;
    }

    if (_preparingCheckout || _processingOrder) return;
    _preparingCheckout = true;
    _showProcessingPage(context.l10n.statusProcessing);
    try {
      final addressService = Provider.of<AddressService>(context, listen: false);
      await addressService.fetchAddresses();
    } catch (e) {
      if (mounted) {
        TopToast.show(context, 'Could not load delivery addresses. Please try again.', type: ToastType.error);
      }
      return;
    } finally {
      _preparingCheckout = false;
      _hideProcessingPage();
    }

    if (!mounted) return;

    final selectedItems = cartItems.where((i) => selectedCartIds.contains(i['id'])).toList();
    final checkoutItems = selectedItems.map((item) {
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      final color = item['color'] ?? item['selected_color'] ?? '';
      return CheckoutItem(
        name: getLocalizedProductName(item, context).isEmpty ? context.l10n.unknownProduct : getLocalizedProductName(item, context),
        image: item['image'],
        subtitle: color.toString().isNotEmpty ? context.l10n.colorAndQuantity(getLocalizedColorName(color, context), qty) : context.l10n.quantityOnly(qty),
        price: price,
        quantity: qty,
      );
    }).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final selectedItemsCount = selectedCartIds.length;
            final selectedQuantity = checkoutItems.fold<int>(0, (sum, item) => sum + item.quantity);
            return CheckoutSheet(
              title: context.l10n.secureCheckoutTitle(selectedItemsCount, selectedQuantity),
              items: checkoutItems,
              appliedVoucher: appliedVoucher,
              onTapVoucher: () {
                _showVoucherBottomSheet(setCheckoutState: setModalState);
              },
              paymentOptions: [
                PaymentOption(
                  title: context.l10n.walletPaymentTitle,
                  subtitle: context.l10n.payFromWallet,
                  icon: Icons.account_balance_wallet_rounded,
                  value: 'Wallet Balance',
                ),
                PaymentOption(
                  title: 'PayPal',
                  subtitle: context.l10n.paySecurelyPaypal,
                  icon: Icons.payment_rounded,
                  value: 'PayPal',
                ),
              ],
              initialPaymentMethod: selectedPaymentMethod,
              baseDeliveryFee: baseDeliveryFee,
              onConfirm: (address, paymentMethod, finalTotal, effectiveDeliveryFee, discount) async {
                Navigator.pop(context);

                final addrStr = address['address_line'] ?? address['street'] ?? '';
                final postcodeStr = address['postcode'] ?? '';

                if (paymentMethod.contains('Wallet')) {
                  final walletService = Provider.of<WalletService>(context, listen: false);
                  if (walletService.balance < finalTotal) {
                    if (mounted) {
                      TopToast.show(
                        context,
                        'Insufficient balance - Top up',
                        type: ToastType.error,
                      );
                    }
                    return;
                  }
                  if (mounted) {
                    _processCheckout(addrStr, postcodeStr, finalTotal: finalTotal);
                  }
                } else if (paymentMethod.toLowerCase().contains('paypal')) {
                  final paid = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => PayPalCheckout(amount: finalTotal)),
                  );
                  if (paid == true) {
                    if (mounted) {
                      _processCheckout(addrStr, postcodeStr, finalTotal: finalTotal);
                    }
                  } else {
                    if (mounted) {
                      TopToast.show(context, 'PayPal payment cancelled or failed', type: ToastType.error);
                    }
                  }
                }
              },
            );
          },
        );
      },
    );
  }

  Future<void> _processCheckout(String address, String postcode, {double finalTotal = 0.0}) async {
    if (_processingOrder || !mounted) return;
    _processingOrder = true;
    _showProcessingPage(context.l10n.statusProcessing);
    try {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);

    // Only checkout selected items!
    final selectedItems = cartItems.where((i) => selectedCartIds.contains(i['id'])).toList();
    final selectedIds = selectedItems.map((i) => i['id'] as int).toList();

    final itemsPayload = selectedItems.map((i) => {
      'product_id': i['product_id'],
      'quantity': i['quantity'],
      'price': i['price'],
      'color': i['color'] ?? i['selected_color'],
      'name': i['name'] ?? i['product_name'],
      'image': i['image'] ?? i['image_url'],
      'specification': i['specification'] ?? i['dimensions'] ?? i['color'] ?? i['selected_color'],
    }).toList();

    final res = await api.placeOrder({
      'user_id': auth.userId,
      'items': itemsPayload,
      'cart_item_ids': selectedIds,
      'delivery_fee': effectiveDeliveryFee,
      'discount': voucherDiscount,
      'voucher_code': appliedVoucher?['code'],
      'shipping_address': address,
      'postcode': postcode,
      'payment_method': selectedPaymentMethod,
    });

    if (!mounted) return;
    if (res['success'] == true) {
      final int? orderId = (res['order_id'] as num?)?.toInt();
      final badgeProvider = Provider.of<BadgeProvider>(context, listen: false);
      badgeProvider.notifyNewOrder();
      badgeProvider.refreshBadges();
      final purchasedIds = selectedIds.toSet();
      setState(() {
        cartItems = cartItems.where((item) => !purchasedIds.contains(item['id'])).toList();
        selectedCartIds.removeAll(purchasedIds);
        appliedVoucher = null;
      });
      // The order API has already removed these rows. Refresh shared cart state
      // in the background so the empty state appears without waiting on wallet I/O.
      _loadCart();
      final String orderNumber = res['order_number'] ?? '';
      if (selectedPaymentMethod.contains('Wallet')) {
        final walletService = Provider.of<WalletService>(context, listen: false);
        final walletRes = await walletService.walletApply(
          amount: -finalTotal,
          type: 'payment',
          description: 'Order $orderNumber',
          orderId: orderId,
        );
        if (walletRes['success'] != true) {
          TopToast.show(context, walletRes['message'] ?? 'Wallet payment failed', type: ToastType.error);
          return;
        }
      }

      TopToast.show(
        context,
        context.l10n.orderPlacedToast(orderNumber),
        type: ToastType.success,
        duration: const Duration(seconds: 2),
      );
    } else {
      TopToast.show(
        context,
        res['message'] ?? 'Checkout failed. Please try again.',
        type: ToastType.error,
      );
    }
    } catch (e) {
      if (mounted) {
        TopToast.show(context, 'Order failed. Please try again.', type: ToastType.error);
      }
    } finally {
      _processingOrder = false;
      _hideProcessingPage();
    }
  }

  Widget _buildEmptyCart() {
    _emptyCartRecommendations ??=
        Provider.of<ApiService>(context, listen: false).getTrendingProducts(8);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18),
          Center(
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppTheme.accent(context).withOpacity(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                size: 38,
                color: AppTheme.accent(context),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              context.l10n.cartEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.text(context),
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                context.l10n.cartEmptyDesc,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.subtext(context),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            context.l10n.trendingProducts,
            style: TextStyle(
              color: AppTheme.text(context),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 204,
            child: FutureBuilder<List>(
              future: _emptyCartRecommendations,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: AppTheme.accent(context)),
                  );
                }
                final products = snapshot.data ?? const [];
                if (products.isEmpty) {
                  return Center(
                    child: Text(
                      context.l10n.noFurnitureCategory,
                      style: TextStyle(color: AppTheme.subtext(context)),
                    ),
                  );
                }
                return Listener(
                  onPointerDown: (_) {
                    _recommendationsTouched = true;
                    _recommendationsTimer?.cancel();
                  },
                  child: ListView.separated(
                  controller: _recommendationsController,
                  scrollDirection: Axis.horizontal,
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final id = (product['id'] as num?)?.toInt();
                    final name = getLocalizedProductName(product, context);
                    final price = (product['price'] as num?)?.toDouble() ?? 0;
                    return SizedBox(
                      width: 148,
                      child: Material(
                        color: AppTheme.card(context),
                        borderRadius: BorderRadius.circular(14),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: id == null
                              ? null
                              : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductDetailScreen(productId: id),
                                    ),
                                  ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: SizedBox(
                                  width: double.infinity,
                                  child: buildProductImage(product['image'], fit: BoxFit.cover),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name.isEmpty ? context.l10n.unknownProduct : name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppTheme.text(context),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'RM ${price.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        color: AppTheme.accent(context),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                );
              },
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                Navigator.maybePop(context);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.text(context),
                side: BorderSide(color: AppTheme.border(context)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                context.l10n.startShopping,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    if (!auth.isLoggedIn) {
      return Scaffold(
        backgroundColor: AppTheme.bg(context),
        appBar: AppBar(
          backgroundColor: AppTheme.bg(context),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(context.l10n.shoppingCart, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        ),
        body: Container(
          decoration: AppTheme.backgroundDecoration(context),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppTheme.borderColor(context).withOpacity(0.15),
                    child: Icon(Icons.shopping_cart_outlined, size: 45, color: AppTheme.borderColor(context)),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Sign In Required',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Please login or register to view your shopping cart, select items, apply vouchers, and checkout securely.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.subtext(context), fontSize: 14, height: 1.5),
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
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                      },
                      child: const Text('Login / Register', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (loading) {
      return Scaffold(
        backgroundColor: AppTheme.bg(context),
        appBar: AppBar(
          backgroundColor: AppTheme.bg(context),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(context.l10n.shoppingCart, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        ),
        body: Container(
          decoration: AppTheme.backgroundDecoration(context),
          child: Center(child: CircularProgressIndicator(color: isDark ? AppTheme.borderColor(context) : Colors.black)),
        ),
      );
    }

    final allSelected = cartItems.isNotEmpty && selectedCartIds.length == cartItems.length;
    final selectedQuantity = cartItems
        .where((item) => selectedCartIds.contains(item['id']))
        .fold<int>(0, (sum, item) => sum + ((item['quantity'] as num?)?.toInt() ?? 0));

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(context.l10n.shoppingCart, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
      ),
      body: Container(
        decoration: AppTheme.backgroundDecoration(context),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cartItems.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: _toggleSelectAll,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppTheme.borderColor(context),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                allSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                color: allSelected ? AppTheme.borderColor(context) : Colors.grey,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${context.l10n.selectAll} (${selectedCartIds.length}/${cartItems.length})',
                                style: TextStyle(
                                  color: allSelected ? (isDark ? AppTheme.borderColor(context) : Colors.black) : (isDark ? Colors.grey[400] : Colors.grey[700]),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Cart Items List
              Expanded(
                child: cartItems.isEmpty
                    ? _buildEmptyCart()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: cartItems.length,
                        itemBuilder: (_, i) {
                          final item = cartItems[i];
                          final itemId = item['id'] as int;
                          final isSelected = selectedCartIds.contains(itemId);
                          final qty = (item['quantity'] as num).toInt();

                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.card(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppTheme.borderColor(context),
                                width: isSelected ? 1.5 : 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark ? AppTheme.borderColor(context).withOpacity(0.08) : Colors.black.withOpacity(0.04),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Sleek Check Button beside item
                                GestureDetector(
                                  onTap: () => _toggleSelectItem(itemId),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    margin: const EdgeInsets.only(right: 10),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected ? AppTheme.borderColor(context) : Colors.transparent,
                                      border: Border.all(
                                        color: AppTheme.borderColor(context),
                                        width: 2,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      size: 14,
                                      color: isSelected ? Colors.black : Colors.transparent,
                                    ),
                                  ),
                                ),

                                // Item Image
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: buildProductImage(item['image'], width: 75, height: 75, fit: BoxFit.contain),
                                ),
                                const SizedBox(width: 12),

                                // Title, Color, Price
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['name'] ?? item['product_name'] ?? 'Product',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppTheme.text(context),
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      if (item['color'] != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.card(context),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                                          ),
                                          child: Text(
                                            'Color: ${item['color']}',
                                            style: TextStyle(
                                              color: isDark ? Colors.grey[400] : Colors.black87,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'RM ${(item['price'] as num? ?? 0).toDouble().toStringAsFixed(2)}',
                                        style: TextStyle(
                                          color: isDark ? AppTheme.borderColor(context) : Colors.black,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Quantity Controls (+ / -) & Trash Button
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    // Trash Button
                                    GestureDetector(
                                      onTap: () => _updateQuantity(item, 0),
                                      child: Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error, size: 22),
                                      ),
                                    ),
                                    const SizedBox(height: 10),

                                    // Interactive Quantity + / - Bar
                                    Container(
                                      decoration: BoxDecoration(
                                        color: AppTheme.card(context),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: AppTheme.borderColor(context)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Minus Button
                                          InkWell(
                                            onTap: () => _updateQuantity(item, qty - 1),
                                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(10)),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                              child: Icon(Icons.remove, color: isDark ? AppTheme.borderColor(context) : Colors.black, size: 16),
                                            ),
                                          ),
                                          // Quantity Display
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8),
                                            child: Text(
                                              '$qty',
                                              style: TextStyle(
                                                color: isDark ? Colors.white : Colors.black,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          // Plus Button
                                          InkWell(
                                            onTap: () {
                                              final stock = (item['stock'] as num?)?.toInt() ?? 999;
                                              if (qty >= stock) {
                                                TopToast.show(context, 'Cannot add more. Only $stock left in stock.', type: ToastType.warning);
                                                return;
                                              }
                                              _updateQuantity(item, qty + 1);
                                            },
                                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                              child: Icon(Icons.add, color: isDark ? AppTheme.borderColor(context) : Colors.black, size: 16),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),

              // Voucher Tile & Checkout Bar
              if (cartItems.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.card(context),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    border: Border(
                      top: BorderSide(
                        color: AppTheme.borderColor(context),
                        width: 1.5,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark ? Colors.black.withOpacity(0.4) : Colors.black.withOpacity(0.06),
                        blurRadius: 15,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Member Voucher Banner / Tile
                      GestureDetector(
                        onTap: _showVoucherBottomSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.borderColor(context),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.confirmation_number_outlined,
                                color: AppTheme.borderColor(context),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: appliedVoucher != null
                                    ? Row(
                                        children: [
                                          Text(
                                            context.l10n.voucherLabel,
                                            style: TextStyle(
                                              color: isDark ? Colors.white : Colors.black,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            '${appliedVoucher!['code']} ',
                                            style: TextStyle(
                                              color: AppTheme.borderColor(context),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            appliedVoucher!['discount_type'] == 'free_shipping'
                                                ? context.l10n.freeShipping
                                                : (appliedVoucher!['discount_type'] == 'service'
                                                    ? getLocalizedVoucherDiscountLabel(appliedVoucher!, context)
                                                    : '(-RM ${voucherDiscount.toStringAsFixed(2)})'),
                                            style: TextStyle(
                                              color: isDark ? Color(0xFF81C784) : Colors.black87,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Text(
                                        selectedSubtotal >= 100
                                            ? context.l10n.voucherAvailable
                                            : context.l10n.applyVoucherOrRewards,
                                        style: TextStyle(
                                          color: selectedSubtotal >= 100
                                              ? AppTheme.borderColor(context)
                                              : (isDark ? Colors.grey[400] : Colors.grey[700]),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                color: AppTheme.borderColor(context),
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Price Summary Lines
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n.cartTypeAndQuantity(selectedCartIds.length, selectedQuantity),
                            style: TextStyle(
                              color: isDark ? Colors.grey[400] : Colors.grey[700],
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            'RM ${selectedSubtotal.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n.deliveryAndInstallation,
                            style: TextStyle(
                              color: isDark ? Colors.grey[400] : Colors.grey[700],
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            selectedCartIds.isEmpty
                                ? 'RM 0.00'
                                : (effectiveDeliveryFee == 0 ? context.l10n.freeDelivery.toUpperCase() : 'RM ${baseDeliveryFee.toStringAsFixed(2)}'),
                            style: TextStyle(
                              color: effectiveDeliveryFee == 0 && selectedCartIds.isNotEmpty
                                  ? (isDark ? Color(0xFF81C784) : Colors.black87)
                                  : (isDark ? Colors.white : Colors.black),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      if (voucherDiscount > 0) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              context.l10n.voucherDiscount(appliedVoucher!['code'].toString()),
                              style: TextStyle(
                                color: AppTheme.borderColor(context),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '- RM ${voucherDiscount.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: AppTheme.borderColor(context),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                      Divider(height: 20, color: isDark ? Colors.white24 : Colors.grey[300]),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n.total,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                          Text(
                            'RM ${finalTotal.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.borderColor(context) : Colors.black,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Checkout Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedCartIds.isNotEmpty
                                ? AppTheme.borderColor(context)
                                : (isDark ? Colors.grey[700] : Colors.grey[300]),
                            foregroundColor: selectedCartIds.isNotEmpty
                                ? (isDark ? Colors.black : Colors.white)
                                : (isDark ? Colors.white70 : Colors.grey[600]),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: selectedCartIds.isNotEmpty ? 4 : 0,
                          ),
                          onPressed: selectedCartIds.isNotEmpty ? _showCheckoutBottomSheet : () {
                            TopToast.show(context, context.l10n.selectAtLeastOneCartItem, type: ToastType.warning);
                          },
                          child: Text(
                            selectedCartIds.isNotEmpty
                                ? context.l10n.proceedToCheckoutCount(selectedCartIds.length)
                                : context.l10n.selectItemsToCheckout,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
