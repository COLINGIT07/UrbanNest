import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/l10n_extension.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/voucher_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/theme_service.dart';
import '../services/address_service.dart';
import '../services/wallet_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/badge_provider.dart';
import '../services/cart_provider.dart';
import '../widgets/badge_widgets.dart';
import '../utils/constants.dart';
import '../utils/l10n_helpers.dart';
import '../utils/top_toast.dart';
import '../services/rewards_service.dart';
import '../widgets/address_form_sheet.dart';
import '../utils/app_toast.dart';
import '../paypal_checkout.dart';
import '../widgets/checkout_sheet.dart';
import 'model_3d_screen.dart';
import 'login_screen.dart';
import 'cart_screen.dart';
import 'order_tracking_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;
  final bool isGift;
  final int? giftTierRank;
  final Map<String, dynamic>? giftData;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.isGift = false,
    this.giftTierRank,
    this.giftData,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> with RouteAware {
  Map? product;
  bool loading = true;
  bool isWishlisted = false;
  bool isAddedToCart = false;
  String? selectedColorName;
  String? displayImage;
  int quantity = 1;

  bool get isGiftMode => widget.isGift || (product != null && product!['is_reward_gift'] == true);

  List<dynamic> adminColors = [];
  List<dynamic> reviewsList = [];
  bool loadingReviews = false;

  int selectedStarFilter = 0; // 0 = All Stars, 1-5 = 1..5 Stars
  String selectedSortOption = 'Newest'; // 'Newest', 'Highest Rating', 'Lowest Rating', 'Most Helpful'
  bool _isDescriptionExpanded = false;
  bool _preparingCheckout = false;
  bool _processingOrder = false;
  bool _isProcessingDialogOpen = false;

  bool _isRewardVoucher(String code) => VoucherModel.isTierRewardCode(code);

  int _getVoucherRequiredItems(String code) => VoucherModel.requiredPurchasedItems(code);

  Color _resolveColor(String name) {
    final n = name.toLowerCase().trim();
    if (n.contains('red') || n.contains('ruby') || n.contains('crimson') || n.contains('maroon')) return Color(0xFFE53935);
    if (n.contains('green') || n.contains('emerald') || n.contains('olive') || n.contains('mint')) return Color(0xFF2E7D32);
    if (n.contains('blue') || n.contains('royal') || n.contains('navy') || n.contains('cyan') || n.contains('sky')) return Color(0xFF1565C0);
    if (n.contains('black') || n.contains('charcoal') || n.contains('dark')) return Color(0xFF212121);
    if (n.contains('yellow') || n.contains('mustard') || n.contains('gold') || n.contains('amber')) return Color(0xFFFBC02D);
    if (n.contains('white') || n.contains('snow') || n.contains('ivory')) return Color(0xFFF5F5F5);
    if (n.contains('cream') || n.contains('beige') || n.contains('sand') || n.contains('tan') || n.contains('khaki')) return Color(0xFFF5F5DC);
    if (n.contains('brown') || n.contains('wood') || n.contains('walnut') || n.contains('chocolate') || n.contains('oak')) return Color(0xFF795548);
    if (n.contains('grey') || n.contains('gray') || n.contains('silver') || n.contains('ash')) return Color(0xFF757575);
    if (n.contains('pink') || n.contains('rose') || n.contains('blush')) return Color(0xFFE91E63);
    if (n.contains('purple') || n.contains('violet') || n.contains('plum')) return Color(0xFF9C27B0);
    if (n.contains('orange') || n.contains('peach') || n.contains('coral')) return Color(0xFFFF9800);
    return AppTheme.borderColor(context);
  }

  PageRoute<dynamic>? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) appRouteObserver.unsubscribe(this);
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    _load();
  }

  void _applyPurchasedStock(int purchasedQuantity) {
    if (!mounted || product == null || purchasedQuantity <= 0) return;
    final currentStock = (product!['stock'] as num?)?.toInt() ?? 0;
    final int nextStock = currentStock > purchasedQuantity
        ? currentStock - purchasedQuantity
        : 0;
    final nextQuantity = nextStock == 0
        ? 1
        : (quantity > nextStock ? nextStock : quantity);
    setState(() {
      product = Map<String, dynamic>.from(product!)..['stock'] = nextStock;
      quantity = nextQuantity;
    });
  }

  Future<void> _load() async {
    final api = Provider.of<ApiService>(context, listen: false);
    final auth = Provider.of<AuthService>(context, listen: false);

    Map? p = await api.getProduct(widget.productId);
    if (p == null && widget.giftData != null) {
      p = widget.giftData;
    }

    if (auth.isLoggedIn) {
      final wish = await api.isProductWishlisted(
        auth.userId,
        widget.productId,
        userEmail: auth.user?['email']?.toString(),
      );
      bool inCart = false;
      int cartQty = 1;
      try {
        final cartItem = await Supabase.instance.client
            .from('cart')
            .select('id, quantity')
            .eq('user_id', auth.userId)
            .eq('product_id', widget.productId)
            .maybeSingle();
        if (cartItem != null) {
          inCart = true;
          cartQty = (cartItem['quantity'] as num).toInt();
        }
      } catch (_) {}

      setState(() {
        isWishlisted = wish;
        isAddedToCart = inCart;
        if (inCart && cartQty > 0) {
          quantity = cartQty;
        }
      });
    }

    setState(() {
      product = p;
      loading = false;
      if (p != null) {
        displayImage = p['image'];
        final mainColorName = p['color_name'] ?? p['main_color_name'] ?? 'Standard Color';
        final mainColorImg = p['color_image'] ?? p['main_color_image'];
        final mainGlb = p['model_3d'] ?? p['ar_model'];

        final mainColorObj = {
          'name': mainColorName,
          'image': p['image'],
          'color_image': mainColorImg,
          'glb_url': mainGlb,
        };

        List<dynamic> list = [];
        if (p['colors'] != null && (p['colors'] as List).isNotEmpty) {
          list = List.from(p['colors']);
        } else {
          list = [mainColorObj];
        }

        List<dynamic> dedup = [];
        Set<String> seen = {};
        for (var c in list) {
          if (c is Map) {
            final name = (c['name'] ?? '').toString().trim().toLowerCase();
            final img = (c['image'] ?? '').toString().trim();
            final key = '$name|$img';
            if (!seen.contains(key)) {
              seen.add(key);
              dedup.add(c);
            }
          }
        }

        adminColors = dedup.isNotEmpty ? dedup : [mainColorObj];
        selectedColorName = adminColors[0]['name'] ?? 'Standard Color';
        if (adminColors[0]['image'] != null && adminColors[0]['image'].toString().isNotEmpty) {
          displayImage = adminColors[0]['image'];
        }
      }
    });

    _loadReviews();
  }

  void _changeQuantity(int newQty) async {
    final stock = (product?['stock'] as num?)?.toInt() ?? 0;
    if (newQty < 1) return;
    if (newQty > stock) {
      TopToast.show(context, 'Maximum available stock is $stock', type: ToastType.warning);
      return;
    }

    setState(() => quantity = newQty);

    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    if (auth.isLoggedIn && isAddedToCart) {
      await api.updateCartQuantityByProduct(auth.userId, widget.productId, newQty, color: selectedColorName);
    }
  }

  Future<void> _loadReviews() async {
    final api = Provider.of<ApiService>(context, listen: false);
    setState(() => loadingReviews = true);
    try {
      final res = await api.getProductReviews(widget.productId);
      setState(() {
        reviewsList = List.from(res);
        loadingReviews = false;
      });
    } catch (_) {
      setState(() => loadingReviews = false);
    }
  }

  List<dynamic> get displayedReviews {
    List<dynamic> list = List.from(reviewsList);

    if (selectedStarFilter > 0) {
      list = list.where((r) {
        final int rRating = (r['rating'] as num?)?.toInt() ?? 5;
        return rRating == selectedStarFilter;
      }).toList();
    }

    list.sort((a, b) {
      if (selectedSortOption == 'Highest Rating') {
        final num rA = a['rating'] ?? 0;
        final num rB = b['rating'] ?? 0;
        return rB.compareTo(rA);
      } else if (selectedSortOption == 'Lowest Rating') {
        final num rA = a['rating'] ?? 0;
        final num rB = b['rating'] ?? 0;
        return rA.compareTo(rB);
      } else if (selectedSortOption == 'Most Helpful') {
        final int hA = (a['helpful_count'] as num?)?.toInt() ?? 0;
        final int hB = (b['helpful_count'] as num?)?.toInt() ?? 0;
        return hB.compareTo(hA);
      } else {
        final String dtA = a['created_at']?.toString() ?? '';
        final String dtB = b['created_at']?.toString() ?? '';
        return dtB.compareTo(dtA);
      }
    });

    return list;
  }

  Future<void> _toggleWishlist() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);

    if (!auth.isLoggedIn) {
      TopToast.show(context, 'Please login first to add to wishlist', type: ToastType.warning);
      return;
    }

    final res = await api.toggleWishlist(
      auth.userId,
      widget.productId,
      userEmail: auth.user?['email']?.toString(),
    );
    if (!mounted) return;

    if (res['success'] == true) {
      setState(() {
        isWishlisted = res['isWishlisted'] == true;
      });
      TopToast.show(
        context,
        isWishlisted ? 'Added to Wishlist!' : 'Removed from Wishlist',
        type: isWishlisted ? ToastType.success : ToastType.info,
      );
    } else {
      TopToast.show(context, res['message'] ?? 'Failed to update wishlist', type: ToastType.error);
    }
  }

  Future<void> _toggleCart() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    if (!auth.isLoggedIn) {
      AppToast.show(context, 'Please login first to add items to cart', type: ToastType.warning);
      return;
    }
    if (isGiftMode) {
      AppToast.show(context, 'Gift items cannot be added to the cart', type: ToastType.error);
      return;
    }

    if (!isAddedToCart) {
      final res = await api.addToCart(auth.userId, widget.productId, quantity: quantity, color: selectedColorName);
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() => isAddedToCart = true);
        Provider.of<CartProvider>(context, listen: false).fetchCart(auth.userId);
        Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
        AppToast.show(
          context,
          context.l10n.addedToCart,
          type: ToastType.success,
          actionLabel: context.l10n.shoppingCart,
          onAction: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            );
          },
        );
      } else {
        AppToast.show(context, res['message'] ?? 'Failed to add to cart', type: ToastType.error);
      }
    } else {
      final res = await api.removeFromCartByProduct(auth.userId, widget.productId, color: selectedColorName);
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() => isAddedToCart = false);
        Provider.of<CartProvider>(context, listen: false).fetchCart(auth.userId);
        Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
        AppToast.show(context, 'Removed from cart', type: ToastType.info);
      } else {
        AppToast.show(context, res['message'] ?? 'Failed to remove from cart', type: ToastType.error);
      }
    }
  }

  void _showProcessingPage(String message) {
    if (!mounted || _isProcessingDialogOpen) return;
    _isProcessingDialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: AppTheme.card(dialogCtx),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  minHeight: 5,
                  color: AppTheme.borderColor(dialogCtx),
                  backgroundColor: AppTheme.text(dialogCtx).withValues(alpha: 0.12),
                ),
                const SizedBox(height: 18),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.text(dialogCtx),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) {
      _isProcessingDialogOpen = false;
    });
  }

  void _hideProcessingPage() {
    if (_isProcessingDialogOpen && mounted && Navigator.of(context, rootNavigator: true).canPop()) {
      _isProcessingDialogOpen = false;
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  void _directBuyNow() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn) {
      TopToast.show(context, context.l10n.pleaseLoginToPurchase, type: ToastType.warning);
      return;
    }

    if (_preparingCheckout || _processingOrder) return;
    _preparingCheckout = true;
    _showProcessingPage(context.l10n.statusProcessing);

    late final List<String> usedVouchers;
    late final List<String> claimedVouchers;
    late final int userPurchasedItems;
    late final List<Map<String, dynamic>> availableVouchers;

    try {
      final api = Provider.of<ApiService>(context, listen: false);
      final addressService = Provider.of<AddressService>(context, listen: false);
      usedVouchers = await api.getUsedVouchers(auth.userId);
      claimedVouchers = await api.getClaimedRewards(auth.userId);
      userPurchasedItems = await api.getUserPurchasedItemCount(auth.userId);
      await addressService.fetchAddresses();

      final List<Map<String, dynamic>> loadedVouchers = [];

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
        debugPrint('Error fetching db vouchers in ProductDetailScreen: $e');
      }

      availableVouchers = VoucherModel.withBuiltInOffers(loadedVouchers);
    } catch (e) {
      if (mounted) {
        TopToast.show(context, 'Could not prepare checkout. Please try again.', type: ToastType.error);
      }
      return;
    } finally {
      _preparingCheckout = false;
      _hideProcessingPage();
    }

    String selectedPaymentMethod = 'UrbanNest Wallet Balance';
    Map<String, dynamic>? appliedVoucher;

    final double itemPrice = (product?['price'] as num?)?.toDouble() ?? 0.0;
    final double baseDeliveryFee = 50.0;

    final TextEditingController voucherCtrl = TextEditingController();

    if (!mounted) return;

    void _showVoucherModal(StateSetter setModalState) {
      final validVouchers = availableVouchers.where((v) {
        final code = v['code'];
        if (usedVouchers.contains(code)) return false;
        if (_isRewardVoucher(code) && !claimedVouchers.contains(code)) return false;
        final reqItems = _getVoucherRequiredItems(code);
        return userPurchasedItems >= reqItems;
      }).toList();

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.bg(context),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (vCtx) {
          final subtotal = itemPrice * quantity;
          String localizedVoucherDescription(Map<String, dynamic> voucher, double minSpend) =>
              getLocalizedVoucherDescription({...voucher, 'min_spend': minSpend}, context);
          return Material(
            color: AppTheme.bg(vCtx),
            child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(vCtx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.l10n.memberVouchers, style: TextStyle(color: AppTheme.text(vCtx), fontWeight: FontWeight.bold, fontSize: 18)),
                    IconButton(
                      icon: Icon(Icons.close, color: AppTheme.subtext(vCtx)),
                      onPressed: () => Navigator.pop(vCtx),
                    ),
                  ],
                ),
                Divider(color: AppTheme.borderColor(vCtx).withOpacity(0.35), height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: voucherCtrl,
                        style: TextStyle(color: AppTheme.text(vCtx), fontSize: 13),
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: context.l10n.enterVoucherCode,
                          hintStyle: TextStyle(color: AppTheme.subtext(vCtx), fontSize: 12),
                          filled: true,
                          fillColor: AppTheme.card(vCtx),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.borderColor(context),
                        foregroundColor: AppTheme.onAccent(context),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        final inputCode = voucherCtrl.text.trim().toUpperCase();
                        if (inputCode.isEmpty) return;
                        final matched = availableVouchers.firstWhere(
                          (v) => (v['code'] as String).toUpperCase() == inputCode,
                          orElse: () => {},
                        );
                        if (matched.isEmpty) {
                          TopToast.show(context, context.l10n.voucherInvalidWithCode(inputCode), type: ToastType.error);
                          return;
                        }
                        final model = VoucherModel.fromMap(matched);
                        if (!model.isActive) {
                          TopToast.show(context, context.l10n.voucherDisabledWithCode(inputCode), type: ToastType.error);
                          return;
                        }
                        if (subtotal < model.minSpend) {
                          TopToast.show(context, context.l10n.voucherMinSpend(model.minSpend.toStringAsFixed(2)), type: ToastType.error);
                          return;
                        }
                        Navigator.pop(vCtx);
                        setModalState(() {
                          appliedVoucher = model.toMap();
                        });
                        TopToast.show(context, context.l10n.voucherAppliedToast(inputCode, getLocalizedVoucherDiscountLabel(model.toMap(), context)), type: ToastType.success);
                      },
                      child: Text(context.l10n.apply, style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                validVouchers.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(context.l10n.noAvailableVouchers, style: TextStyle(color: AppTheme.subtext(vCtx))),
                        ),
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 300),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: validVouchers.length,
                          itemBuilder: (_, i) {
                            final v = validVouchers[i];
                            final code = v['code'];
                            final minSpend = parseVoucherMinSpend(v);
                            final isEligible = subtotal >= minSpend;
                            final isApplied = appliedVoucher?['code'] == code;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.card(vCtx),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppTheme.borderColor(context), width: isApplied ? 2 : 1),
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
                                      v['discount_type'] == 'free_shipping' ? Icons.local_shipping_rounded : Icons.discount_rounded,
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
                                            Text(code.toString(), style: TextStyle(color: AppTheme.text(vCtx), fontWeight: FontWeight.bold, fontSize: 16)),
                                            const SizedBox(width: 8),
                                            if (isApplied)
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(color: AppTheme.borderColor(context), borderRadius: BorderRadius.circular(6)),
                                                child: Text(context.l10n.applied, style: TextStyle(color: AppTheme.onAccent(vCtx), fontWeight: FontWeight.bold, fontSize: 10)),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(localizedVoucherDescription(Map<String, dynamic>.from(v), minSpend), style: TextStyle(color: AppTheme.subtext(vCtx), fontSize: 12)),
                                        const SizedBox(height: 4),
                                        Text(
                                          isEligible
                                              ? (minSpend <= 0 ? context.l10n.voucherReadyToUse : context.l10n.voucherMinSpendMet(minSpend.toStringAsFixed(0)))
                                              : context.l10n.needMoreToUnlock((minSpend - subtotal).toStringAsFixed(2)),
                                          style: TextStyle(
                                            color: isEligible ? AppTheme.accent(vCtx) : Theme.of(vCtx).colorScheme.error,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  TextButton(
                                    style: TextButton.styleFrom(foregroundColor: isEligible ? AppTheme.borderColor(context) : Colors.grey),
                                    onPressed: () {
                                      Navigator.pop(vCtx);
                                      setModalState(() {
                                        if (isApplied) {
                                          appliedVoucher = null;
                                          TopToast.show(context, context.l10n.voucherRemoved, type: ToastType.info);
                                        } else {
                                          final reqItems = _getVoucherRequiredItems(code);
                                          if (userPurchasedItems < reqItems) {
                                            TopToast.show(
                                              context,
                                              context.l10n.voucherTierRequirement(reqItems, userPurchasedItems),
                                              type: ToastType.error,
                                              duration: const Duration(milliseconds: 3500),
                                            );
                                            return;
                                          }
                                          if (subtotal < minSpend) {
                                            TopToast.show(
                                              context,
                                              context.l10n.voucherMinSpend(minSpend.toStringAsFixed(2)),
                                              type: ToastType.error,
                                            );
                                            return;
                                          }
                                          appliedVoucher = v;
                                          TopToast.show(context, context.l10n.voucherAppliedToast(code.toString(), getLocalizedVoucherDiscountLabel(v, context)), type: ToastType.success);
                                        }
                                      });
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
          ));
        },
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return CheckoutSheet(
              title: context.l10n.directCheckoutTitle(1),
              items: [
                CheckoutItem(
                  name: getLocalizedProductName(product, context).isEmpty ? context.l10n.unknownProduct : getLocalizedProductName(product, context),
                  image: displayImage ?? product?['image'],
                  subtitle: context.l10n.colorAndQuantity(getLocalizedColorName(selectedColorName, context), quantity),
                  price: itemPrice,
                  quantity: quantity,
                ),
              ],
              appliedVoucher: appliedVoucher,
              onTapVoucher: () => _showVoucherModal(setModalState),
              paymentOptions: [
                PaymentOption(
                  title: context.l10n.walletPaymentTitle,
                  subtitle: context.l10n.payFromWallet,
                  icon: Icons.account_balance_wallet_rounded,
                  value: 'UrbanNest Wallet Balance',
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
                Navigator.pop(ctx);

                final addrStr = address['address_line'] ?? address['street'] ?? '';
                final postcodeStr = address['postcode'] ?? '';

                if (paymentMethod.contains('Wallet')) {
                  final walletService = Provider.of<WalletService>(context, listen: false);
                  if (walletService.balance < finalTotal) {
                    if (mounted) {
                      TopToast.show(
                        context,
                        context.l10n.insufficientBalanceTopUp,
                        type: ToastType.error,
                      );
                    }
                    return;
                  }
                  if (mounted) {
                    _processDirectOrder(
                      addrStr,
                      postcodeStr,
                      paymentMethod,
                      effectiveDeliveryFee,
                      finalTotal: finalTotal,
                      discount: discount,
                      voucherCode: appliedVoucher?['code'],
                    );
                  }
                } else if (paymentMethod.toLowerCase().contains('paypal')) {
                  final success = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PayPalCheckout(amount: finalTotal),
                    ),
                  );
                  if (success == true) {
                    if (mounted) {
                      _processDirectOrder(
                        addrStr,
                        postcodeStr,
                        paymentMethod,
                        effectiveDeliveryFee,
                        finalTotal: finalTotal,
                        discount: discount,
                        voucherCode: appliedVoucher?['code'],
                      );
                    }
                  } else if (mounted) {
                    TopToast.show(this.context, 'PayPal payment cancelled or failed', type: ToastType.error);
                  }
                } else {
                  if (mounted) {
                    _processDirectOrder(
                      addrStr,
                      postcodeStr,
                      paymentMethod,
                      effectiveDeliveryFee,
                      finalTotal: finalTotal,
                      discount: discount,
                      voucherCode: appliedVoucher?['code'],
                    );
                  }
                }
              },
            );
          },
        );
      },
    );
  }

  Future<void> _processDirectOrder(
    String address,
    String postcode,
    String paymentMethod,
    double deliveryFee, {
    double finalTotal = 0.0,
    double discount = 0.0,
    String? voucherCode,
  }) async {
    if (_processingOrder || !mounted) return;
    _processingOrder = true;
    _showProcessingPage(context.l10n.statusProcessing);
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final api = Provider.of<ApiService>(context, listen: false);

      final double price = (product?['price'] as num?)?.toDouble() ?? 0.0;
      final itemsPayload = [{
        'product_id': widget.productId,
        'quantity': quantity,
        'price': price,
        'color': selectedColorName,
      }];

      final res = await api.placeOrder({
        'user_id': auth.userId,
        'items': itemsPayload,
        'cart_item_ids': [],
        'delivery_fee': deliveryFee,
        'discount': discount,
        'voucher_code': voucherCode,
        'shipping_address': address,
        'postcode': postcode,
        'payment_method': paymentMethod,
      });

      if (!mounted) return;
      if (res['success'] == true) {
        // The order item was inserted successfully and stock was deducted by
        // Supabase; update this screen immediately instead of showing stale stock.
        _applyPurchasedStock(quantity);
        final int? orderId = (res['order_id'] as num?)?.toInt();
        final String orderNumber = res['order_number'] ?? '';
        if (paymentMethod.contains('Wallet')) {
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
        final badgeProvider = Provider.of<BadgeProvider>(context, listen: false);
        badgeProvider.notifyNewOrder();
        badgeProvider.refreshBadges();
        TopToast.show(
          context,
          context.l10n.orderPlacedToast(orderNumber),
          type: ToastType.success,
          duration: const Duration(seconds: 4),
        );
      } else {
        TopToast.show(
          context,
          res['message'] ?? 'Direct buy failed. Please try again.',
          type: ToastType.error,
        );
      }
    } catch (e) {
      if (mounted) {
        TopToast.show(context, 'Direct buy failed. Please try again.', type: ToastType.error);
      }
    } finally {
      _processingOrder = false;
      _hideProcessingPage();
    }
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${dt.day} ${months[dt.month - 1]}, ${dt.year}';
    } catch (_) {
      return '';
    }
  }

  int _countStars(int starNum) {
    return reviewsList.where((r) => ((r['rating'] as num?)?.toInt() ?? 5) == starNum).length;
  }

  void _openWriteReviewModal() async {
    final auth = Provider.of<AuthService>(context, listen: false);

    if (!auth.isLoggedIn) {
      TopToast.show(context, 'Please log in to write a review', type: ToastType.warning);
      return;
    }

    final api = Provider.of<ApiService>(context, listen: false);
    final hasPurchased = await api.hasUserPurchasedProduct(auth.userId, widget.productId);

    if (!hasPurchased) {
      if (mounted) {
        TopToast.show(
          context,
          'Only customers who purchased this product can review it.',
          type: ToastType.warning,
        );
      }
      return;
    }

    final currentUserUuid = Supabase.instance.client.auth.currentUser?.id;
    Map<String, dynamic>? existingReview;

    for (var r in reviewsList) {
      final rUser = r['user_id']?.toString();
      if ((currentUserUuid != null && rUser == currentUserUuid) ||
          (rUser == auth.userId.toString())) {
        existingReview = Map<String, dynamic>.from(r);
        break;
      }
    }

    if (mounted) {
      _showReviewFormSheet(existingReview: existingReview);
    }
  }

  void _showReviewFormSheet({Map<String, dynamic>? existingReview}) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);

    int selectedRating = (existingReview?['rating'] as num?)?.toInt() ?? 0;
    final commentCtrl = TextEditingController(text: existingReview?['comment']?.toString() ?? '');
    bool isSubmitting = false;
    String? formError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInsets = MediaQuery.of(ctx).viewInsets.bottom;
            final isEdit = existingReview != null;

            final starDescriptions = [
              'Tap stars to rate',
              '1 Star - Poor',
              '2 Stars - Fair',
              '3 Stars - Average',
              '4 Stars - Good',
              '5 Stars - Excellent!',
            ];

            return Container(
              padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInsets + 20),
              decoration: BoxDecoration(
                color: Color(0xFF1A1A1A),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[600],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEdit ? 'Edit Your Review' : 'Write a Review',
                          style: TextStyle(
                            color: AppTheme.borderColor(context),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (formError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                formError!,
                                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Center(
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              final starValue = index + 1;
                              final isFilled = starValue <= selectedRating;
                              return IconButton(
                                iconSize: 36,
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                icon: Icon(
                                  isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                  color: isFilled ? AppTheme.borderColor(context) : Colors.grey[600],
                                ),
                                onPressed: () {
                                  setSheetState(() {
                                    selectedRating = starValue;
                                    formError = null;
                                  });
                                },
                              );
                            }),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            starDescriptions[selectedRating.clamp(0, 5)],
                            style: TextStyle(
                              color: selectedRating > 0 ? AppTheme.borderColor(context) : Colors.grey[500],
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Your Review / Feedback',
                      style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: commentCtrl,
                      maxLines: 4,
                      maxLength: 300,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Share your experience with this product...',
                        hintStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                        counterStyle: TextStyle(color: Colors.grey[500], fontSize: 11),
                        filled: true,
                        fillColor: Color(0xFF262626),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: AppTheme.borderColor(context), width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.borderColor(context),
                          foregroundColor: AppTheme.onAccent(context),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (selectedRating <= 0) {
                                  setSheetState(() {
                                    formError = 'Please select a star rating (1 to 5 stars).';
                                  });
                                  return;
                                }

                                setSheetState(() {
                                  isSubmitting = true;
                                  formError = null;
                                });

                                final currentUserUuid = Supabase.instance.client.auth.currentUser?.id ?? auth.userId.toString();
                                final username = auth.user?['name'] ?? auth.user?['email']?.split('@')[0] ?? 'Member';

                                final res = await api.submitOrUpdateReview(
                                  productId: widget.productId,
                                  userId: currentUserUuid,
                                  username: username,
                                  rating: selectedRating,
                                  comment: commentCtrl.text.trim(),
                                  existingReviewId: existingReview?['id']?.toString(),
                                );

                                if (!mounted) return;

                                if (res['success'] == true) {
                                  Navigator.pop(ctx);
                                  TopToast.show(
                                    context,
                                    isEdit ? 'Review updated successfully!' : 'Review submitted successfully!',
                                    type: ToastType.success,
                                  );
                                  _loadReviews();
                                } else {
                                  final err = res['message']?.toString() ?? 'Failed to submit review';
                                  debugPrint('Review error: $err');
                                  setSheetState(() {
                                    isSubmitting = false;
                                    formError = err;
                                  });
                                  TopToast.show(context, err, type: ToastType.error);
                                }
                              },
                        child: isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                              )
                            : Text(
                                isEdit ? 'Update Review' : 'Submit Review',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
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

  Future<void> _deleteUserReview(String reviewId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(ctx),
        title: Text(context.l10n.deleteReview, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        content: Text(context.l10n.deleteReviewConfirm, style: TextStyle(color: AppTheme.text(ctx))),
        actions: [
          TextButton(
            child: Text(context.l10n.cancel, style: TextStyle(color: Colors.grey)),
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
      final api = Provider.of<ApiService>(context, listen: false);
      final res = await api.deleteReview(reviewId: reviewId, productId: widget.productId);

      if (mounted) {
        if (res['success'] == true) {
          TopToast.show(context, 'Review deleted', type: ToastType.success);
          _loadReviews();
        } else {
          final err = res['message']?.toString() ?? 'Failed to delete review';
          debugPrint('Delete review error: $err');
          TopToast.show(context, err, type: ToastType.error);
        }
      }
    }
  }

  Widget _buildDescriptionSection(BuildContext context) {
    final rawDesc = product?['description']?.toString() ?? '';
    final descText = rawDesc.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.description,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.text(context),
          ),
        ),
        const SizedBox(height: 10),
        if (descText.isEmpty)
          Text(
            context.l10n.noDescriptionAvailable,
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
              fontStyle: FontStyle.italic,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final textStyle = TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppTheme.text(context),
              );
              final textSpan = TextSpan(text: descText, style: textStyle);
              final tp = TextPainter(
                text: textSpan,
                maxLines: 4,
                textDirection: TextDirection.ltr,
              )..layout(maxWidth: constraints.maxWidth);

              final bool isLongText = tp.didExceedMaxLines;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    descText,
                    style: textStyle,
                    softWrap: true,
                    maxLines: _isDescriptionExpanded ? null : 4,
                    overflow: _isDescriptionExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                  ),
                  if (isLongText) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isDescriptionExpanded = !_isDescriptionExpanded;
                        });
                      },
                      child: Text(
                        _isDescriptionExpanded ? context.l10n.showLess : context.l10n.showMore,
                        style: TextStyle(
                          color: AppTheme.borderColor(context),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _buildSpecificationsSection(BuildContext context) {
    Map<String, dynamic>? dimsMap;
    final rawDims = product?['dimensions'];
    if (rawDims is Map) {
      dimsMap = Map<String, dynamic>.from(rawDims);
    } else if (rawDims is String && rawDims.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDims);
        if (decoded is Map) {
          dimsMap = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    if (dimsMap == null || dimsMap.isEmpty) {
      return const SizedBox.shrink();
    }

    String dimensionValue(dynamic value, String unit) {
      final raw = value?.toString().trim() ?? '';
      if (raw.isEmpty || raw.toLowerCase().contains(unit)) return raw;
      return '$raw $unit';
    }

    final String width = dimensionValue(dimsMap['width'], 'cm');
    final String height = dimensionValue(dimsMap['height'], 'cm');
    final String depth = dimensionValue(dimsMap['depth'], 'cm');
    final String weight = dimensionValue(dimsMap['weight'], 'kg');

    final hasWidth = width.isNotEmpty;
    final hasHeight = height.isNotEmpty;
    final hasDepth = depth.isNotEmpty;
    final hasWeight = weight.isNotEmpty;

    if (!hasWidth && !hasHeight && !hasDepth && !hasWeight) {
      return const SizedBox.shrink();
    }

    Widget buildSpecItem(String label, String value) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.card(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(color: AppTheme.subtext(context), fontSize: 11),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(color: AppTheme.text(context), fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.specifications,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.text(context),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            if (hasWidth) buildSpecItem(context.l10n.width, width),
            if (hasHeight) buildSpecItem(context.l10n.height, height),
            if (hasDepth) buildSpecItem(context.l10n.depth, depth),
            if (hasWeight) buildSpecItem(context.l10n.weight, weight),
          ],
        ),
      ],
    );
  }

  void _startGiftClaimFlowFromDetail(BuildContext context, int tierRank) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn) {
      AppToast.show(context, 'Please log in to claim your gift.', type: ToastType.warning);
      return;
    }

    final addressService = Provider.of<AddressService>(context, listen: false);
    await addressService.fetchAddresses();
    if (!mounted) return;

    Map<String, dynamic>? selectedAddress = addressService.defaultAddress;

    if (addressService.addresses.isEmpty) {
      final added = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: const AddressFormSheet(),
        ),
      );
      if (added == true) {
        await addressService.fetchAddresses();
        selectedAddress = addressService.defaultAddress;
      }
    }

    if (addressService.addresses.isEmpty || selectedAddress == null) {
      AppToast.show(context, 'Please add a shipping address to claim your gift.', type: ToastType.warning);
      return;
    }

    if (!mounted) return;
    _showClaimConfirmationSheetFromDetail(context, tierRank, selectedAddress);
  }

  void _showClaimConfirmationSheetFromDetail(
    BuildContext context,
    int tierRank,
    Map<String, dynamic> initialAddress,
  ) {
    Map<String, dynamic> activeAddress = initialAddress;
    bool claiming = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final auth = Provider.of<AuthService>(context, listen: false);
            final rewardsService = Provider.of<RewardsService>(context, listen: false);
            final addressService = Provider.of<AddressService>(context, listen: false);

            final double realPrice = (product?['price'] as num?)?.toDouble() ?? 89.0;
            final String name = getLocalizedProductName(product, context).isEmpty ? context.l10n.freeGift : getLocalizedProductName(product, context);
            final String image = displayImage ?? product?['image'] ?? '';

            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.card(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4), width: 1.5),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: AppTheme.subtext(context).withOpacity(0.4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.l10n.claimFreeGift, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                        IconButton(
                          icon: Icon(Icons.close, color: AppTheme.subtext(context)),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.bg(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                              imageUrl: image,
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                width: 70, height: 70, color: Colors.grey[800],
                                child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.borderColor(context))),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                width: 70, height: 70, color: Colors.grey[800],
                                child: Icon(Icons.card_giftcard, color: AppTheme.borderColor(context)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.text(context)), maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(context.l10n.freeDelivery, style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 16)),
                                    SizedBox(width: 8),
                                    Text('RM ${realPrice.toStringAsFixed(2)}', style: TextStyle(color: AppTheme.subtext(context), fontSize: 12, decoration: TextDecoration.lineThrough)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.l10n.shippingAddress, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                        TextButton.icon(
                          onPressed: () async {
                            final picked = await showModalBottomSheet<Map<String, dynamic>>(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (sheetCtx) => Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppTheme.card(context),
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(context.l10n.selectAddress, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.text(context))),
                                    SizedBox(height: 12),
                                    ...addressService.addresses.map((addr) => ListTile(
                                      title: Text(addr['label'] ?? addr['address_line'] ?? context.l10n.addressLine, style: TextStyle(color: AppTheme.text(context))),
                                      subtitle: Text('${addr['address_line'] ?? ''}, ${addr['postcode'] ?? ''}', style: TextStyle(color: AppTheme.subtext(context))),
                                      onTap: () => Navigator.pop(sheetCtx, addr),
                                    )),
                                    if (addressService.addresses.length < 3)
                                      ElevatedButton.icon(
                                        onPressed: () async {
                                          Navigator.pop(sheetCtx);
                                          final added = await showModalBottomSheet<bool>(
                                            context: context,
                                            isScrollControlled: true,
                                            backgroundColor: Colors.transparent,
                                            builder: (formCtx) => Padding(
                                              padding: EdgeInsets.only(bottom: MediaQuery.of(formCtx).viewInsets.bottom),
                                              child: const AddressFormSheet(),
                                            ),
                                          );
                                          if (added == true) {
                                            await addressService.fetchAddresses();
                                          }
                                        },
                                        icon: const Icon(Icons.add),
                                        label: Text(context.l10n.addShippingAddress),
                                      ),
                                  ],
                                ),
                              ),
                            );
                            if (picked != null) {
                              setSheetState(() => activeAddress = picked);
                            }
                          },
                          icon: Icon(Icons.edit_outlined, size: 16, color: AppTheme.borderColor(context)),
                          label: Text(context.l10n.change, style: TextStyle(color: AppTheme.borderColor(context), fontSize: 13)),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.bg(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.location_on_outlined, color: AppTheme.borderColor(context), size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(activeAddress['recipient_name'] ?? activeAddress['label'] ?? 'Main Address', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.text(context))),
                                if ((activeAddress['phone'] ?? '').toString().isNotEmpty)
                                  Text(activeAddress['phone'].toString(), style: TextStyle(fontSize: 12, color: AppTheme.subtext(context))),
                                Text('${activeAddress['address_line'] ?? activeAddress['street'] ?? ''}, ${[activeAddress['city'], activeAddress['state'], activeAddress['postcode']].where((part) => part != null && part.toString().trim().isNotEmpty).join(', ')}', style: TextStyle(fontSize: 12, color: AppTheme.subtext(context)), maxLines: 2, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.l10n.deliveryFee, style: TextStyle(fontSize: 13, color: AppTheme.subtext(context))),
                        Text(context.l10n.freeDelivery, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.green)),
                      ],
                    ),
                    const Divider(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.borderColor(context),
                          foregroundColor: AppTheme.onAccent(context),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: claiming
                            ? null
                            : () async {
                                setSheetState(() => claiming = true);
                                final res = await rewardsService.claimTierGift(
                                  auth.userId,
                                  tierRank,
                                  widget.productId,
                                  addressId: activeAddress['id'],
                                );
                                setSheetState(() => claiming = false);

                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);

                                if (res['success'] == true) {
                                  final String orderNum = res['order_number'] ?? '';
                                  final int? orderId = (res['order_id'] as num?)?.toInt();
                                  AppToast.show(context, res['message'] ?? 'Gift claimed! Order #$orderNum is pending', type: ToastType.success);
                                  if (orderId != null) {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(builder: (_) => OrderTrackingScreen(orderId: orderId)),
                                    );
                                  }
                                } else {
                                  AppToast.show(context, res['message'] ?? 'Failed to claim gift', type: ToastType.error);
                                }
                              },
                        child: claiming
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                            : Text(context.l10n.claimFreeGift, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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

  @override
  Widget build(BuildContext context) {
    final stock = (product?['stock'] as num?)?.toInt() ?? 0;
    final isOutOfStock = stock <= 0;
    final raw360Enabled = product?['is_360_enabled'];
    final modelUrl = resolveModelUrl(
      product?['model_3d'] ?? product?['ar_model'],
      productName: product?['name']?.toString(),
    );
    final is360Enabled = raw360Enabled == null
        ? modelUrl.isNotEmpty
        : (raw360Enabled == true ||
            raw360Enabled == 1 ||
            raw360Enabled == '1' ||
            raw360Enabled == 'true') &&
            modelUrl.isNotEmpty;
    final double realPrice = (product?['price'] as num?)?.toDouble() ?? 89.0;

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Consumer<BadgeProvider>(
            builder: (context, badgeProvider, _) => IconButton(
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
              tooltip: 'View Cart',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                );
              },
            ),
          ),
          if (!isGiftMode)
            IconButton(
              icon: Icon(isWishlisted ? Icons.favorite : Icons.favorite_border, color: isWishlisted ? Colors.redAccent : AppTheme.borderColor(context)),
              onPressed: _toggleWishlist,
            ),
        ],
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
          : product == null
              ? Center(child: Text(context.l10n.productNotFound, style: TextStyle(color: AppTheme.text(context))))
              : Container(
                  decoration: AppTheme.backgroundDecoration(context),
                  child: SafeArea(
                    child: RefreshIndicator(
                      color: AppTheme.borderColor(context),
                      backgroundColor: AppTheme.card(context),
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Product Image Carousel / Header
                            Center(
                              child: Container(
                                height: 280,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: AppTheme.card(context),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: buildProductImage(displayImage, width: double.infinity, height: 280, fit: BoxFit.cover),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Product Name & GIFT Badge
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    getLocalizedProductName(product, context),
                                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                                  ),
                                ),
                                if (isGiftMode) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.borderColor(context),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      localizedUiText(context, 'GIFT', '礼品', 'HADIAH'),
                                      style: TextStyle(color: AppTheme.onAccent(context), fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),

                            // Price Line
                            if (isGiftMode) ...[
                              Row(
                                children: [
                                  Text(
                                    localizedUiText(context, 'FREE', '免费', 'PERCUMA'),
                                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.borderColor(context)),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'RM ${realPrice.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: AppTheme.subtext(context),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    localizedUiText(context, 'Worth RM ${realPrice.toStringAsFixed(2)}', '价值 RM ${realPrice.toStringAsFixed(2)}', 'Bernilai RM ${realPrice.toStringAsFixed(2)}'),
                                    style: TextStyle(fontSize: 12, color: AppTheme.subtext(context)),
                                  ),
                                ],
                              ),
                            ] else ...[
                              Text(
                                'RM ${realPrice.toStringAsFixed(2)}',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.borderColor(context)),
                              ),
                            ],
                            const SizedBox(height: 16),

                            // Color selector
                            if (adminColors.isNotEmpty) ...[
                              Text(context.l10n.selectColorPrompt(getLocalizedColorName(selectedColorName ?? context.l10n.standardColor, context)), style: TextStyle(color: AppTheme.subtext(context), fontSize: 13)),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                children: adminColors.map((c) {
                                  final cName = c['name'] ?? 'Color';
                                  final cSwatchImg = c['color_image'] ?? c['swatch_image'];
                                  final cItemImg = c['image'];
                                  final isSelected = selectedColorName == cName;

                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        selectedColorName = cName;
                                        final targetImg = (cItemImg != null && cItemImg.toString().isNotEmpty)
                                            ? cItemImg.toString()
                                            : (product?['image'] ?? '');
                                        if (targetImg.isNotEmpty) {
                                          displayImage = targetImg;
                                        }
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: isSelected ? AppTheme.borderColor(context) : Colors.transparent, width: 2),
                                      ),
                                      child: CircleAvatar(
                                        radius: 20,
                                        backgroundColor: _resolveColor(cName),
                                        child: (cSwatchImg != null && cSwatchImg.toString().isNotEmpty)
                                            ? ClipOval(child: Image.network(cSwatchImg.toString(), width: 36, height: 36, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()))
                                            : (isSelected ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                            const SizedBox(height: 24),

                            // Stock Status & Shipping Info
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.card(context),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderColor(context)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(isOutOfStock ? Icons.cancel : Icons.check_circle, color: isOutOfStock ? Colors.redAccent : AppTheme.borderColor(context), size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          isOutOfStock
                                              ? localizedUiText(context, 'Out of stock', '暂时缺货', 'Kehabisan stok')
                                              : localizedUiText(context, 'In stock & ready to ship ($stock left)', '有现货，可立即发货（剩余 $stock 件）', 'Stok tersedia, sedia dihantar ($stock unit)'),
                                          softWrap: true,
                                          style: TextStyle(color: isOutOfStock ? Colors.redAccent : AppTheme.borderColor(context), fontSize: 13, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.local_shipping_outlined, color: AppTheme.borderColor(context), size: 16),
                                      const SizedBox(width: 8),
                                      Text(isGiftMode ? context.l10n.freeGiftDelivery : context.l10n.homeDeliveryAvailable, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Description Section
                            _buildDescriptionSection(context),
                            const SizedBox(height: 24),

                            // Specifications Section (Dimensions)
                            _buildSpecificationsSection(context),
                            const SizedBox(height: 24),

                          // 3D & AR Interactive Buttons
                          if (is360Enabled) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.card(context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.threed_rotation, color: AppTheme.borderColor(context), size: 20),
                                      SizedBox(width: 8),
                                      Text(context.l10n.immersive360Title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.text(context))),
                                    ],
                                  ),
                                  SizedBox(height: 8),
                                  Text(context.l10n.immersive360Description,
                                      style: TextStyle(color: AppTheme.subtext(context), fontSize: 13)),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        String activeGlb = modelUrl;
                                        final activeColorMatch = adminColors.firstWhere(
                                          (c) => c is Map && c['name'] == selectedColorName,
                                          orElse: () => null,
                                        );
                                        if (activeColorMatch != null &&
                                            activeColorMatch['glb_url'] != null &&
                                            activeColorMatch['glb_url'].toString().trim().isNotEmpty) {
                                          activeGlb = resolveModelUrl(
                                            activeColorMatch['glb_url'].toString(),
                                            productName: product!['name']?.toString(),
                                          );
                                        }

                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => Model3DScreen(
                                              productId: widget.productId,
                                              modelUrl: activeGlb,
                                              name: getLocalizedProductName(product, context),
                                              imageUrl: displayImage ?? product!['image'],
                                              dimensions: product!['dimensions'] is Map<String, dynamic>
                                                  ? product!['dimensions']
                                                  : null,
                                              colors: adminColors,
                                              initialColorName: selectedColorName,
                                            ),
                                          ),
                                        );
                                      },
                                      icon: Icon(Icons.threed_rotation, color: AppTheme.onAccent(context), size: 18),
                                      label: Text(context.l10n.viewIn3D, style: TextStyle(color: AppTheme.onAccent(context), fontWeight: FontWeight.bold)),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.borderColor(context),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 30),
                          ],

                          // Bottom Action Bar: Gift Claim vs Normal Purchase
                          if (isGiftMode) ...[
                            Consumer<RewardsService>(
                              builder: (context, rewardsService, _) {
                                final userTierIdx = rewardsService.currentTierIndex;
                                final tierRank = widget.giftTierRank ?? (product?['gift_tier_rank'] as num?)?.toInt() ?? 1;
                                final bool isTierReached = (userTierIdx + 1) >= tierRank;

                                final claimRecord = rewardsService.getClaimForTierOrProduct(tierRank, widget.productId);
                                final String? orderStatus = claimRecord?['orders']?['status']?.toString().toUpperCase();
                                final int? orderId = (claimRecord?['orders']?['id'] as num?)?.toInt() ?? (claimRecord?['redeemed_order_id'] as num?)?.toInt();
                                final bool isClaimed = claimRecord != null && orderStatus != 'CANCELLED';

                                String btnLabel = localizedUiText(context, 'Claim this gift', '领取此礼品', 'Tuntut hadiah ini');
                                VoidCallback? btnAction = () => _startGiftClaimFlowFromDetail(context, tierRank);
                                bool btnEnabled = true;

                                if (isOutOfStock && !isClaimed) {
                                  btnLabel = localizedUiText(context, 'Out of stock', '暂时缺货', 'Kehabisan stok');
                                  btnEnabled = false;
                                  btnAction = null;
                                } else if (!isTierReached) {
                                  final tierName = localizedTierName(tierRank - 1, context);
                                  btnLabel = localizedUiText(context, 'Reach $tierName to unlock', '达到 $tierName 等级即可解锁', 'Capai tahap $tierName untuk membuka hadiah');
                                  btnEnabled = false;
                                  btnAction = null;
                                } else if (isClaimed) {
                                  final localizedStatus = getLocalizedOrderStatus(orderStatus, context);
                                  btnLabel = localizedUiText(context, 'View Gift Order ($localizedStatus)', '查看礼品订单（$localizedStatus）', 'Lihat pesanan hadiah ($localizedStatus)');
                                  btnAction = () {
                                    if (orderId != null) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => OrderTrackingScreen(orderId: orderId)),
                                      );
                                    }
                                  };
                                }

                                return Column(
                                  children: [
                                    SizedBox(
                                      width: double.infinity,
                                      height: 52,
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: btnEnabled ? AppTheme.borderColor(context) : Theme.of(context).disabledColor,
                                          foregroundColor: btnEnabled ? AppTheme.onAccent(context) : AppTheme.subtext(context),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                        ),
                                        onPressed: rewardsService.isClaiming ? null : btnAction,
                                        child: rewardsService.isClaiming
                                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppTheme.onAccent(context), strokeWidth: 2))
                                            : Text(btnLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Center(
                                      child: Text(
                                        context.l10n.freeGiftDelivery,
                                        style: TextStyle(color: AppTheme.subtext(context), fontSize: 12),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ] else ...[
                            LayoutBuilder(builder: (context, c) {
                              final narrow = c.maxWidth < 380;

                              final stepper = Container(
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppTheme.card(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(Icons.remove, color: AppTheme.borderColor(context), size: 18),
                                      onPressed: () => _changeQuantity(quantity - 1),
                                    ),
                                    Text('$quantity', style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.text(context))),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(Icons.add, color: AppTheme.borderColor(context), size: 18),
                                      onPressed: () => _changeQuantity(quantity + 1),
                                    ),
                                  ],
                                ),
                              );

                              Widget actionButton(String label, IconData icon, VoidCallback? onTap, {bool isCart = false}) {
                                return SizedBox(
                                  height: 52,
                                  child: ElevatedButton.icon(
                                    onPressed: onTap,
                                    icon: Icon(icon, size: 18),
                                    label: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(label, maxLines: 1, softWrap: false),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      backgroundColor: isOutOfStock
                                          ? Theme.of(context).disabledColor
                                          : (isCart && isAddedToCart ? AppTheme.card(context) : AppTheme.borderColor(context)),
                                      foregroundColor: isOutOfStock
                                          ? AppTheme.subtext(context)
                                          : (isCart && isAddedToCart ? AppTheme.text(context) : AppTheme.onAccent(context)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: isCart && isAddedToCart
                                            ? BorderSide(color: AppTheme.borderColor(context), width: 1)
                                            : BorderSide.none,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final addBtn = Expanded(child: actionButton(isOutOfStock ? context.l10n.outOfStock : (isAddedToCart ? context.l10n.addedToCart : context.l10n.addToCart), isAddedToCart ? Icons.check_circle_rounded : Icons.shopping_cart_outlined, isOutOfStock ? null : _toggleCart, isCart: true));
                              final buyBtn = Expanded(child: actionButton(context.l10n.buyNow, Icons.flash_on_rounded, isOutOfStock ? null : _directBuyNow));

                              if (narrow) {
                                return Column(children: [
                                  Align(alignment: Alignment.centerLeft, child: stepper),
                                  const SizedBox(height: 10),
                                  Row(children: [addBtn, const SizedBox(width: 10), buyBtn]),
                                ]);
                              }
                              return Row(children: [stepper, const SizedBox(width: 10), addBtn, const SizedBox(width: 10), buyBtn]);
                            }),
                          ],
                          const SizedBox(height: 35),

                          // Customer Reviews Section (Hidden for gifts)
                          if (!isGiftMode) ...[
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppTheme.card(context),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        context.l10n.reviews,
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.rate_review_outlined, color: AppTheme.borderColor(context)),
                                        tooltip: context.l10n.writeAReview,
                                        onPressed: _openWriteReviewModal,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Text(
                                        reviewsList.isEmpty
                                            ? '0.0'
                                            : (reviewsList.map((r) => (r['rating'] as num?)?.toDouble() ?? 5.0).reduce((a, b) => a + b) / reviewsList.length).toStringAsFixed(1),
                                        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                                      ),
                                      const SizedBox(width: 16),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: List.generate(
                                              5,
                                              (index) {
                                                final avg = reviewsList.isEmpty
                                                    ? 0.0
                                                    : (reviewsList.map((r) => (r['rating'] as num?)?.toDouble() ?? 5.0).reduce((a, b) => a + b) / reviewsList.length);
                                                final isFilled = (index + 1) <= avg.round();
                                                return Icon(
                                                  isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                                  color: AppTheme.borderColor(context),
                                                  size: 18,
                                                );
                                              },
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            context.l10n.reviewCountSummary(reviewsList.length),
                                            style: TextStyle(color: AppTheme.subtext(context), fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  ...List.generate(5, (index) {
                                    final star = 5 - index;
                                    final count = _countStars(star);
                                    final total = reviewsList.isEmpty ? 1 : reviewsList.length;
                                    final pct = count / total;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        children: [
                                          Text('$star ★', style: TextStyle(color: AppTheme.text(context), fontSize: 12)),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: pct,
                                                backgroundColor: Colors.grey[800],
                                                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.borderColor(context)),
                                                minHeight: 6,
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: 10),
                                          Text('$count', style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Reviews List below Card
                            if (reviewsList.isNotEmpty) ...[
                              Text(
                                '${context.l10n.reviews} (${reviewsList.length})',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                              ),
                              const SizedBox(height: 12),
                              ...reviewsList.map((r) {
                                final rMap = Map<String, dynamic>.from(r);
                                final rRating = (rMap['rating'] as num?)?.toInt() ?? 5;
                                final rComment = rMap['comment']?.toString() ?? '';
                                final rUser = rMap['username']?.toString() ?? rMap['users']?['name']?.toString() ?? context.l10n.verifiedBuyer;
                                final rDate = _formatDate(rMap['created_at']?.toString());

                                final authUserUuid = Supabase.instance.client.auth.currentUser?.id;
                                final auth = Provider.of<AuthService>(context, listen: false);
                                final isOwnReview = (authUserUuid != null && rMap['user_id']?.toString() == authUserUuid) ||
                                    (rMap['user_id']?.toString() == auth.userId.toString());

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.card(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isOwnReview ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.2),
                                      width: isOwnReview ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 16,
                                            backgroundColor: AppTheme.borderColor(context).withOpacity(0.2),
                                            child: Text(
                                              rUser.isNotEmpty ? rUser[0].toUpperCase() : 'U',
                                              style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 13),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Text(
                                                      rUser,
                                                      style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 14),
                                                    ),
                                                    if (isOwnReview) ...[
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                        decoration: BoxDecoration(
                                                          color: AppTheme.borderColor(context),
                                                          borderRadius: BorderRadius.circular(4),
                                                        ),
                                                        child: Text(
                                                          context.l10n.reviewAuthorYou,
                                                          style: TextStyle(color: AppTheme.onAccent(context), fontSize: 9, fontWeight: FontWeight.bold),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Row(
                                                  children: [
                                                    ...List.generate(
                                                      5,
                                                      (starIdx) => Icon(
                                                        starIdx < rRating ? Icons.star_rounded : Icons.star_outline_rounded,
                                                        color: starIdx < rRating ? AppTheme.borderColor(context) : Colors.grey,
                                                        size: 14,
                                                      ),
                                                    ),
                                                    if (rDate.isNotEmpty) ...[
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        rDate,
                                                        style: TextStyle(color: AppTheme.subtext(context), fontSize: 11),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (isOwnReview) ...[
                                            IconButton(
                                              icon: Icon(Icons.edit_outlined, color: AppTheme.borderColor(context), size: 18),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () => _showReviewFormSheet(existingReview: rMap),
                                            ),
                                            SizedBox(width: 10),
                                            IconButton(
                                              icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error, size: 18),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () => _deleteUserReview(rMap['id'].toString()),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (rComment.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Text(
                                          rComment,
                                          style: TextStyle(color: AppTheme.text(context), fontSize: 13),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ],
                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
    );
  }
}
