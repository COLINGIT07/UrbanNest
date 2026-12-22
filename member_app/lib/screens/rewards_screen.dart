import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/l10n_extension.dart';
import '../services/rewards_service.dart';
import '../services/auth_service.dart';
import '../services/address_service.dart';
import '../services/badge_provider.dart';
import '../widgets/address_form_sheet.dart';
import '../utils/constants.dart';
import '../utils/l10n_helpers.dart';
import '../utils/app_toast.dart';
import 'product_detail_screen.dart';
import 'order_tracking_screen.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  int selectedTierIndex = 0;
  late final PageController _pageCtrl;
  bool _initializedPage = false;
  String? _claimingVoucherCode;

  final List<Map<String, dynamic>> tiers = [
    {
      'id': 0,
      'rank': 1,
      'name': 'Urban Seeker',
      'threshold': 0,
      'nextThreshold': 5,
      'cardColor': Color(0xFF1E2822),
      'textColor': Color(0xFF81C784),
      'accentColor': Color(0xFF81C784),
      'subtitle': 'Welcome Tier • Buy 5 items to unlock Explorer',
    },
    {
      'id': 1,
      'rank': 2,
      'name': 'Urban Explorer',
      'threshold': 5,
      'nextThreshold': 15,
      'cardColor': Color(0xFF33291E),
      'textColor': AppColors.gold,
      'accentColor': AppColors.gold,
      'subtitle': 'Valid through 31/12/2026 • 5-14 items',
    },
    {
      'id': 2,
      'rank': 3,
      'name': 'Urban Pioneer',
      'threshold': 15,
      'nextThreshold': 30,
      'cardColor': Color(0xFF3A231C),
      'textColor': Color(0xFFFF8A65),
      'accentColor': Color(0xFFFF8A65),
      'subtitle': 'Valid through 31/12/2026 • 15-29 items',
    },
    {
      'id': 3,
      'rank': 4,
      'name': 'Urban Master',
      'threshold': 30,
      'nextThreshold': 999,
      'cardColor': Color(0xFF221E14),
      'textColor': AppColors.gold,
      'accentColor': AppColors.gold,
      'subtitle': 'VIP Master Tier • 30+ items purchased',
    },
  ];

  @override
  void initState() {
    super.initState();
    final rewardsService = Provider.of<RewardsService>(context, listen: false);
    selectedTierIndex = rewardsService.currentTierIndex;
    _pageCtrl = PageController(
      initialPage: selectedTierIndex,
      viewportFraction: 0.88,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthService>(context, listen: false);
      if (auth.isLoggedIn) {
        Provider.of<RewardsService>(context, listen: false).fetchRewards(auth.userId);
        Provider.of<AddressService>(context, listen: false).fetchAddresses();
      }
    });
  }

  @override
  void dispose() {
    try {
      Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
    } catch (_) {}
    _pageCtrl.dispose();
    super.dispose();
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
        ),
        title: Text(
          context.l10n.membershipTermsTitle,
          style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.rewardsOverview,
                style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.text(context), fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.membershipTermsBody,
                style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, height: 1.5),
              ),
              SizedBox(height: 16),
              Table(
                border: TableBorder.all(color: AppTheme.borderColor(context), width: 1),
                children: [
                  TableRow(
                    decoration: BoxDecoration(color: AppTheme.card(context)),
                    children: [
                      Padding(padding: EdgeInsets.all(8), child: Text(context.l10n.tierColumn, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.borderColor(context)))),
                      Padding(padding: EdgeInsets.all(8), child: Text(context.l10n.nameColumn, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.borderColor(context)))),
                      Padding(padding: EdgeInsets.all(8), child: Text(context.l10n.itemsRequiredColumn, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.borderColor(context)))),
                    ],
                  ),
                  TableRow(children: [
                    Padding(padding: EdgeInsets.all(8), child: Text('Tier 1', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('Urban Seeker', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('0 – 4 items', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                  ]),
                  TableRow(children: [
                    Padding(padding: EdgeInsets.all(8), child: Text('Tier 2', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('Urban Explorer', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('5 – 14 items', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                  ]),
                  TableRow(children: [
                    Padding(padding: EdgeInsets.all(8), child: Text('Tier 3', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('Urban Pioneer', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('15 – 29 items', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                  ]),
                  TableRow(children: [
                    Padding(padding: EdgeInsets.all(8), child: Text('Tier 4', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('Urban Master', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                    Padding(padding: EdgeInsets.all(8), child: Text('30+ items', style: TextStyle(fontSize: 11, color: AppTheme.text(context)))),
                  ]),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Got it', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _claimVoucherReward(String rewardCode, String title) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final rewardsService = Provider.of<RewardsService>(context, listen: false);

    if (auth.userId <= 0) {
      AppToast.show(context, 'Please log in again to claim rewards.', type: ToastType.warning);
      return;
    }

    if (rewardsService.claimedRewards.contains(rewardCode) || _claimingVoucherCode != null) {
      return;
    }

    setState(() => _claimingVoucherCode = rewardCode);
    try {
      final res = await rewardsService.claimReward(auth.userId, rewardCode);
      if (!mounted) return;
      if (res['success'] == true) {
        AppToast.show(context, '🎉 Claimed "$title"! Available in cart vouchers.', type: ToastType.success);
      } else {
        AppToast.show(context, res['message'] ?? 'Failed to claim voucher.', type: ToastType.error);
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(context, 'Failed to claim voucher. Please try again.', type: ToastType.error);
      }
    } finally {
      if (mounted) setState(() => _claimingVoucherCode = null);
    }
  }

  void _startGiftClaimFlow(BuildContext context, Map<String, dynamic> giftProduct, int tierRank) async {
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
    _showClaimConfirmationSheet(context, giftProduct, tierRank, selectedAddress);
  }

  void _showClaimConfirmationSheet(
    BuildContext context,
    Map<String, dynamic> giftProduct,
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

            final double realPrice = (giftProduct['price'] as num?)?.toDouble() ?? 89.0;
            final String name = giftProduct['name'] ?? 'Reward Gift Item';
            final String image = giftProduct['image'] ?? 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600';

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
                        Text(
                          localizedUiText(context, 'Claim Free Gift', '领取免费礼品', 'Tuntut Hadiah Percuma'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.text(context),
                          ),
                        ),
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
                            child: Image.network(
                              image,
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 70,
                                height: 70,
                                color: Colors.grey[800],
                                child: Icon(Icons.card_giftcard, color: AppTheme.borderColor(context)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.text(context),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      'FREE',
                                      style: TextStyle(
                                        color: AppTheme.borderColor(context),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'RM ${realPrice.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        color: AppTheme.subtext(context),
                                        fontSize: 12,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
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
                        Text(
                          'Shipping Address',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.text(context),
                          ),
                        ),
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
                                    Text('Select Address', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.text(context))),
                                    SizedBox(height: 12),
                                    ...addressService.addresses.map((addr) => ListTile(
                                      title: Text(addr['label'] ?? addr['address_line'] ?? 'Address', style: TextStyle(color: AppTheme.text(context))),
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
                                        label: const Text('+ Add Shipping Address'),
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
                          label: Text('Change', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 13)),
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
                                Text(
                                  activeAddress['label'] ?? 'Main Address',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.text(context)),
                                ),
                                Text(
                                  '${activeAddress['address_line'] ?? activeAddress['street'] ?? ''}, ${activeAddress['postcode'] ?? ''}',
                                  style: TextStyle(fontSize: 12, color: AppTheme.subtext(context)),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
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
                        Text('Delivery Fee', style: TextStyle(fontSize: 13, color: AppTheme.subtext(context))),
                        const Text('FREE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.green)),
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
                                  (giftProduct['id'] as num).toInt(),
                                  addressId: activeAddress['id'],
                                );
                                setSheetState(() => claiming = false);

                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);

                                if (res['success'] == true) {
                                  if (context.mounted) {
                                    Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
                                  }
                                  final String orderNum = res['order_number'] ?? '';
                                  final int? orderId = (res['order_id'] as num?)?.toInt();
                                  AppToast.show(
                                    context,
                                    res['message'] ?? 'Gift claimed! Order #$orderNum is pending',
                                    type: ToastType.success,
                                  );
                                  if (orderId != null) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => OrderTrackingScreen(orderId: orderId),
                                      ),
                                    );
                                  }
                                } else {
                                  if (res['code'] == 'ALREADY_CLAIMED' || (res['message']?.toString().toLowerCase().contains('already claimed') ?? false)) {
                                    await rewardsService.fetchRewards(auth.userId);
                                    if (context.mounted) {
                                      Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
                                    }
                                  }
                                  AppToast.show(
                                    context,
                                    res['message'] ?? 'Failed to claim gift',
                                    type: ToastType.error,
                                  );
                                }
                              },
                        child: claiming
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                              )
                            : Text(
                                localizedUiText(context, 'Claim free gift', '领取免费礼品', 'Tuntut hadiah percuma'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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

  @override
  Widget build(BuildContext context) {
    return Consumer<RewardsService>(
      builder: (context, rewardsService, child) {
        if (rewardsService.isLoading && rewardsService.totalPurchasedItems == 0) {
          return Scaffold(
            backgroundColor: AppTheme.bg(context),
            body: Container(
              decoration: AppTheme.backgroundDecoration(context),
              child: Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context))),
            ),
          );
        }

        final int totalPurchasedItems = rewardsService.totalPurchasedItems;
        final int userTierIdx = rewardsService.currentTierIndex;
        final int itemsNeeded = userTierIdx < 3 ? (tiers[userTierIdx]['nextThreshold'] - totalPurchasedItems) : 0;

        if (!_initializedPage && rewardsService.totalPurchasedItems > 0) {
          _initializedPage = true;
          selectedTierIndex = userTierIdx;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_pageCtrl.hasClients && _pageCtrl.page?.round() != userTierIdx) {
              _pageCtrl.jumpToPage(userTierIdx);
            }
          });
        }

        List<Map<String, dynamic>> getVouchersForCard(int idx) {
          switch (idx) {
            case 0:
              return [
                {
                  'code': 'SEEKER10',
                  'title': localizedRewardTitle('SEEKER10', context),
                  'type': 'discount',
                  'icon': Icons.percent,
                },
              ];
            case 1:
              return [
                {
                  'code': 'EXPLORER20',
                  'title': localizedRewardTitle('EXPLORER20', context),
                  'type': 'discount',
                  'icon': Icons.percent,
                },
                {
                  'code': 'SHIPFREE',
                  'title': localizedRewardTitle('SHIPFREE', context),
                  'type': 'shipping',
                  'icon': Icons.local_shipping_outlined,
                },
              ];
            case 2:
              return [
                {
                  'code': 'PIONEER50',
                  'title': localizedRewardTitle('PIONEER50', context),
                  'type': 'discount',
                  'icon': Icons.percent,
                },
                {
                  'code': 'PIONEERSHIP',
                  'title': localizedRewardTitle('PIONEERSHIP', context),
                  'type': 'service',
                  'icon': Icons.build_outlined,
                },
              ];
            case 3:
            default:
              return [
                {
                  'code': 'MASTER80',
                  'title': localizedRewardTitle('MASTER80', context),
                  'type': 'discount',
                  'icon': Icons.percent,
                },
                {
                  'code': 'MASTER100',
                  'title': localizedRewardTitle('MASTER100', context),
                  'type': 'voucher',
                  'icon': Icons.card_giftcard,
                },
              ];
          }
        }

        final bool isUnlocked = selectedTierIndex <= userTierIdx;
        final vouchers = getVouchersForCard(selectedTierIndex).map((r) {
          final code = r['code'] as String;
          final claimed = rewardsService.claimedRewards.contains(code);
          final status = isUnlocked ? (claimed ? 'CLAIMED' : 'CLAIM') : 'UNAVAILABLE';
          return {...r, 'status': status};
        }).toList();

        return Scaffold(
          backgroundColor: AppTheme.bg(context),
          appBar: AppBar(
            backgroundColor: AppTheme.card(context),
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new, color: AppTheme.borderColor(context), size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            centerTitle: true,
            title: Text(
              userTierIdx < 3 && itemsNeeded > 0 ? context.l10n.itemsToLevelUp(itemsNeeded) : context.l10n.highestTierReached,
              style: TextStyle(color: AppTheme.text(context), fontSize: 15, fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.info_outline_rounded, color: AppTheme.borderColor(context), size: 22),
                onPressed: _showTermsDialog,
              ),
            ],
          ),
          body: Container(
            decoration: AppTheme.backgroundDecoration(context),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  // Step Progress Line Indicator with 16px side padding
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              height: 3,
                              margin: const EdgeInsets.symmetric(horizontal: 20),
                              color: AppTheme.subtext(context).withOpacity(0.3),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(4, (index) {
                                final isReached = totalPurchasedItems >= tiers[index]['threshold'];
                                return Column(
                                  children: [
                                    Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isReached ? AppTheme.borderColor(context) : AppTheme.subtext(context).withOpacity(0.4),
                                        border: Border.all(color: AppTheme.card(context), width: 2),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(4, (index) {
                            final isCurrent = index == userTierIdx;
                            return Column(
                              children: [
                                Text(
                                  '${tiers[index]['threshold']}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isCurrent ? AppTheme.borderColor(context) : AppTheme.subtext(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  localizedTierName(index, context),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                                    color: isCurrent ? AppTheme.borderColor(context) : AppTheme.subtext(context),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Swipable Member Tier Cards Carousel (Full screen width, centered with peek style)
                  SizedBox(
                    height: 150,
                    child: PageView.builder(
                      controller: _pageCtrl,
                      padEnds: true,
                      onPageChanged: (idx) => setState(() => selectedTierIndex = idx),
                      itemCount: tiers.length,
                      itemBuilder: (_, index) {
                        final t = tiers[index];
                        final isUserTier = index == userTierIdx;
                        final isUnlocked = totalPurchasedItems >= t['threshold'];

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: t['cardColor'],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4), width: 1.0),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        if (isUserTier)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            margin: const EdgeInsets.only(right: 8),
                                            decoration: BoxDecoration(
                                              color: AppTheme.borderColor(context),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              localizedUiText(context, 'MY TIER', '我的等级', 'TAHAP SAYA'),
                                              style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        Text(
                                          localizedTierName(index, context),
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: t['textColor'],
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          localizedUiText(context, 'Current Accumulated Items: $totalPurchasedItems', '当前累计购买商品：$totalPurchasedItems', 'Jumlah item terkumpul: $totalPurchasedItems'),
                                          style: const TextStyle(
                                            color: Color(0xFFF2F2F2),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          isUnlocked
                                              ? (isUserTier
                                                  ? localizedUiText(context, 'Active Tier Benefits Unlocked', '当前等级奖励已解锁', 'Manfaat tahap ini telah dibuka')
                                                  : localizedUiText(context, 'Congrats! You\'ve surpassed this level!', '恭喜，您已超过此等级！', 'Tahniah, anda telah melepasi tahap ini!'))
                                              : localizedUiText(context, 'Unlocked at ${t['threshold']} items', '购买 ${t['threshold']} 件商品解锁', 'Dibuka selepas membeli ${t['threshold']} item'),
                                          style: TextStyle(
                                            color: isUnlocked
                                                ? const Color(0xFF81C784)
                                                : const Color(0xFFCFD8D3),
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: CircleAvatar(
                                    radius: 24,
                                    backgroundColor: AppTheme.borderColor(context).withOpacity(0.15),
                                    child: Icon(
                                      index == 3
                                          ? Icons.workspace_premium_rounded
                                          : (index == 2 ? Icons.military_tech_rounded : (index == 1 ? Icons.explore_rounded : Icons.star_rounded)),
                                      color: AppTheme.borderColor(context),
                                      size: 26,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Page Dots Indicator
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(tiers.length, (i) {
                        final isSelected = i == selectedTierIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isSelected ? 20 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.borderColor(context) : AppTheme.subtext(context).withOpacity(0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tier Rewards & Free Gifts Section with 16px side padding
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildTierRewardsView(selectedTierIndex, userTierIdx, rewardsService),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTierRewardsView(int cardIndex, int userTierIdx, RewardsService rewardsService) {
    final bool isUnlocked = cardIndex <= userTierIdx;
    final int tierRank = cardIndex + 1;

    List<Map<String, dynamic>> getVouchersForCard(int idx) {
      switch (idx) {
        case 0:
          return [
            {
              'code': 'SEEKER10',
              'title': localizedRewardTitle('SEEKER10', context),
              'type': 'discount',
              'icon': Icons.percent,
            },
          ];
        case 1:
          return [
            {
              'code': 'EXPLORER20',
              'title': localizedRewardTitle('EXPLORER20', context),
              'type': 'discount',
              'icon': Icons.percent,
            },
            {
              'code': 'SHIPFREE',
              'title': localizedRewardTitle('SHIPFREE', context),
              'type': 'shipping',
              'icon': Icons.local_shipping_outlined,
            },
          ];
        case 2:
          return [
            {
              'code': 'PIONEER50',
              'title': localizedRewardTitle('PIONEER50', context),
              'type': 'discount',
              'icon': Icons.percent,
            },
            {
              'code': 'PIONEERSHIP',
              'title': localizedRewardTitle('PIONEERSHIP', context),
              'type': 'service',
              'icon': Icons.build_outlined,
            },
          ];
        case 3:
        default:
          return [
            {
              'code': 'MASTER80',
              'title': localizedRewardTitle('MASTER80', context),
              'type': 'discount',
              'icon': Icons.percent,
            },
            {
              'code': 'MASTER100',
              'title': localizedRewardTitle('MASTER100', context),
              'type': 'voucher',
              'icon': Icons.card_giftcard,
            },
          ];
      }
    }

    final vouchers = getVouchersForCard(cardIndex).map((r) {
      final code = r['code'] as String;
      final claimed = rewardsService.claimedRewards.contains(code);
      final status = isUnlocked ? (claimed ? 'CLAIMED' : 'CLAIM') : 'UNAVAILABLE';
      return {...r, 'status': status};
    }).toList();

    // Rewards row logic (Requirement 4: decide each tier row from claimed_rewards by tier TIER_GIFT_<tier_rank>)
    final claimRecord = rewardsService.getClaimForTierRank(tierRank);
    final String? orderStatus = claimRecord?['orders']?['status']?.toString().toUpperCase();
    final bool isClaimed = claimRecord != null && orderStatus != 'CANCELLED';

    final dbGifts = rewardsService.rewardGifts.where((g) {
      final rank = (g['gift_tier_rank'] as num?)?.toInt() ?? 1;
      return rank == tierRank;
    }).toList();

    Widget rewardsContent;
    if (isClaimed) {
      final int claimedProdId = (claimRecord['product_id'] as num?)?.toInt() ?? 0;
      Map<String, dynamic>? giftData;
      for (var g in dbGifts) {
        if ((g['id'] as num?)?.toInt() == claimedProdId) {
          giftData = g;
          break;
        }
      }
      giftData ??= dbGifts.firstOrNull;

      final String name = giftData?['name'] ?? claimRecord['product_name'] ?? '${tiers[cardIndex]['name']} Reward Gift';
      final double price = (giftData?['price'] as num?)?.toDouble() ?? 89.0;
      final String image = giftData?['image'] ?? 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600';
      final int productId = (giftData?['id'] as num?)?.toInt() ?? claimedProdId;

      rewardsContent = _buildGiftProductCard(
        giftData ?? {'id': productId, 'name': name, 'image': image, 'price': price, 'stock': 1},
        tierRank: tierRank,
        isUnlocked: true,
        rewardsService: rewardsService,
        forceClaimedRecord: claimRecord,
      );
    } else if (dbGifts.isNotEmpty) {
      rewardsContent = Column(
        children: dbGifts.map((gift) => _buildGiftProductCard(gift, tierRank: tierRank, isUnlocked: isUnlocked, rewardsService: rewardsService)).toList(),
      );
    } else {
      rewardsContent = _buildPlaceholderGiftRow(tierRank: tierRank, isUnlocked: isUnlocked, rewardsService: rewardsService);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Upgrade Vouchers Group
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4), width: 1.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context.l10n.upgradeVouchers, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                  Icon(Icons.auto_awesome_outlined, color: AppTheme.borderColor(context), size: 18),
                ],
              ),
              const SizedBox(height: 14),
              ...vouchers.map((r) => _buildVoucherRow(r, rewardsService)),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Rewards Group
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4), width: 1.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context.l10n.rewardsSection, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                  Icon(Icons.card_giftcard, color: AppTheme.borderColor(context), size: 18),
                ],
              ),
              const SizedBox(height: 14),
              rewardsContent,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVoucherRow(Map<String, dynamic> r, RewardsService rewardsService) {
    final status = r['status'] as String;
    final isClaimable = status == 'CLAIM';
    final isClaimed = status == 'CLAIMED';
    final isClaiming = _claimingVoucherCode == r['code'];
    final localizedStatus = isClaimed
        ? context.l10n.claimedRewardStatus
        : (isClaimable ? context.l10n.claimRewardAction : context.l10n.unavailableRewardStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.borderColor(context).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                ),
                child: Icon(r['icon'] as IconData, color: AppTheme.borderColor(context), size: 22),
              ),
              if (isClaimable)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              localizedRewardTitle(r['code'] as String, context),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.text(context),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          if (isClaimable)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.borderColor(context),
                foregroundColor: AppTheme.onAccent(context),
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _claimingVoucherCode != null ? null : () => _claimVoucherReward(r['code'], localizedRewardTitle(r['code'], context)),
              child: isClaiming
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                    )
                  : Text(context.l10n.claimRewardAction, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
            )
          else
            Text(
              localizedStatus,
              style: TextStyle(
                color: isClaimed ? AppTheme.borderColor(context) : AppTheme.subtext(context),
                fontWeight: FontWeight.bold,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGiftProductCard(
    Map<String, dynamic> gift, {
    required int tierRank,
    required bool isUnlocked,
    required RewardsService rewardsService,
    Map<String, dynamic>? forceClaimedRecord,
  }) {
    final int productId = (gift['id'] as num?)?.toInt() ?? 0;
    final String name = getLocalizedProductName(gift, context).isEmpty ? context.l10n.freeGift : getLocalizedProductName(gift, context);
    final double price = (gift['price'] as num?)?.toDouble() ?? 89.0;
    final String image = gift['image'] ?? 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600';

    final claimRecord = forceClaimedRecord ?? rewardsService.getClaimForTierRank(tierRank);
    final String? orderStatus = claimRecord?['orders']?['status']?.toString().toUpperCase();
    final int? orderId = (claimRecord?['orders']?['id'] as num?)?.toInt() ?? (claimRecord?['redeemed_order_id'] as num?)?.toInt();

    final bool isClaimed = claimRecord != null && orderStatus != 'CANCELLED';

    final int reqItems = tierRank == 4 ? 30 : (tierRank == 3 ? 15 : (tierRank == 2 ? 5 : 0));
    final int needed = reqItems - rewardsService.totalPurchasedItems;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isUnlocked ? AppTheme.card(context) : AppTheme.card(context).withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isClaimed
              ? AppTheme.borderColor(context)
              : (isUnlocked ? AppTheme.borderColor(context).withOpacity(0.3) : AppTheme.border(context)),
          width: isClaimed ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: productId > 0
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductDetailScreen(
                      productId: productId,
                      isGift: true,
                      giftTierRank: tierRank,
                      giftData: gift,
                    ),
                  ),
                );
              }
            : null,
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    image,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.borderColor(context).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
                      ),
                      child: Icon(Icons.card_giftcard, color: AppTheme.borderColor(context), size: 22),
                    ),
                  ),
                ),
                if (isUnlocked && !isClaimed && ((gift['stock'] as num?)?.toInt() ?? 0) > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isUnlocked ? AppTheme.text(context) : AppTheme.subtext(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        localizedUiText(context, 'FREE', '免费', 'PERCUMA'),
                        style: TextStyle(
                          color: AppTheme.borderColor(context),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      if (price > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          'RM ${price.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: AppTheme.subtext(context),
                            fontSize: 10,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (!isUnlocked) ...[
                    const SizedBox(height: 2),
                    Text(
                      localizedUiText(context, 'Buy $needed more item${needed > 1 ? 's' : ''} to unlock', '再购买 $needed 件商品即可解锁', 'Beli $needed item lagi untuk membuka'),
                      style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.w500),
                    ),
                  ] else if (isClaimed && orderStatus != null) ...[
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.amber, width: 0.8),
                      ),
                      child: Text(
                        '${localizedUiText(context, 'Status', '状态', 'Status')}: ${getLocalizedOrderStatus(orderStatus, context)}',
                        style: const TextStyle(color: Colors.amber, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Actions Buttons
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (productId > 0)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.borderColor(context),
                      side: BorderSide(color: AppTheme.borderColor(context)),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(
                            productId: productId,
                            isGift: true,
                            giftTierRank: tierRank,
                            giftData: gift,
                          ),
                        ),
                      );
                    },
                    child: Text(localizedUiText(context, 'DETAILS', '详情', 'BUTIRAN'), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                if (productId > 0) const SizedBox(width: 8),
                if (isClaimed && orderId != null)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[800],
                      foregroundColor: AppTheme.borderColor(context),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderTrackingScreen(orderId: orderId),
                        ),
                      );
                    },
                    child: Text(localizedUiText(context, 'VIEW ORDER', '查看订单', 'LIHAT PESANAN'), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
                  )
                else if (isUnlocked)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ((gift['stock'] as num?)?.toInt() ?? 0) <= 0 ? Colors.grey[700] : AppTheme.borderColor(context),
                      foregroundColor: ((gift['stock'] as num?)?.toInt() ?? 0) <= 0 ? Colors.white60 : Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: (rewardsService.isClaiming || ((gift['stock'] as num?)?.toInt() ?? 0) <= 0)
                        ? null
                        : () => _startGiftClaimFlow(context, gift, tierRank),
                    child: Text(
                      ((gift['stock'] as num?)?.toInt() ?? 0) <= 0
                          ? localizedUiText(context, 'OUT OF STOCK', '缺货', 'KEHABISAN STOK')
                          : localizedUiText(context, 'CLAIM', '领取', 'TUNTUT'),
                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderGiftRow({
    required int tierRank,
    required bool isUnlocked,
    required RewardsService rewardsService,
  }) {
    final String tierName = tiers[tierRank - 1]['name'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.borderColor(context).withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
            ),
            child: Icon(Icons.card_giftcard, color: AppTheme.borderColor(context), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  localizedUiText(context, '$tierName Reward Gift', '${localizedTierName(tierRank - 1, context)}礼品', 'Hadiah ${localizedTierName(tierRank - 1, context)}'),
                  style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.giftComingSoon,
                  style: TextStyle(color: AppTheme.subtext(context), fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}