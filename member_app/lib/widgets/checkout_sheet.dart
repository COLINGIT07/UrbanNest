import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/l10n_extension.dart';
import '../models/voucher_model.dart';
import '../services/address_service.dart';
import '../services/wallet_service.dart';
import '../utils/constants.dart';
import '../utils/l10n_helpers.dart';
import 'address_form_sheet.dart';

class CheckoutColors {
  static Color sheetBackground(BuildContext context) => AppTheme.bg(context);
  static Color cardBackground(BuildContext context) => AppTheme.card(context);
  static Color gold(BuildContext context) => AppTheme.accent(context);
  static Color textWhite(BuildContext context) => AppTheme.text(context);
  static Color textSecondary(BuildContext context) => AppTheme.subtext(context);
  static Color unselectedBorder(BuildContext context) => AppTheme.borderColor(context);
  static Color buttonBackground(BuildContext context) => AppTheme.accent(context);
  static Color buttonText(BuildContext context) => AppTheme.onAccent(context);
  static Color successGreen(BuildContext context) => AppColors.success;
  static Color dividerColor(BuildContext context) => AppTheme.borderColor(context);
}

class CheckoutItem {
  final String name;
  final String? image;
  final String? subtitle;
  final double price;
  final int quantity;

  const CheckoutItem({
    required this.name,
    this.image,
    this.subtitle,
    required this.price,
    required this.quantity,
  });
}

class PaymentOption {
  final String title;
  final String subtitle;
  final IconData icon;
  final String value;

  const PaymentOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
  });
}

class CheckoutSheet extends StatefulWidget {
  final String title;
  final List<CheckoutItem> items;
  final List<Map<String, dynamic>>? savedAddresses;
  final Map<String, dynamic>? initialSelectedAddress;
  final Map<String, dynamic>? appliedVoucher;
  final VoidCallback onTapVoucher;
  final List<PaymentOption> paymentOptions;
  final String initialPaymentMethod;
  final double baseDeliveryFee;
  final Function(
    Map<String, dynamic> selectedAddress,
    String selectedPaymentMethod,
    double finalTotal,
    double effectiveDeliveryFee,
    double discount,
  ) onConfirm;

  const CheckoutSheet({
    super.key,
    required this.title,
    required this.items,
    this.savedAddresses,
    this.initialSelectedAddress,
    this.appliedVoucher,
    required this.onTapVoucher,
    required this.paymentOptions,
    required this.initialPaymentMethod,
    this.baseDeliveryFee = 50.0,
    required this.onConfirm,
  });

  @override
  State<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<CheckoutSheet> {
  Map<String, dynamic>? selectedAddress;
  late String selectedPaymentMethod;

  @override
  void initState() {
    super.initState();
    selectedAddress = widget.initialSelectedAddress;
    selectedPaymentMethod = widget.initialPaymentMethod;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AddressService>(context, listen: false).fetchAddresses();
    });
  }

  @override
  void didUpdateWidget(covariant CheckoutSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSelectedAddress != null &&
        oldWidget.initialSelectedAddress != widget.initialSelectedAddress) {
      selectedAddress = widget.initialSelectedAddress;
    }
    if (oldWidget.initialPaymentMethod != widget.initialPaymentMethod) {
      selectedPaymentMethod = widget.initialPaymentMethod;
    }
  }

  void _showAddressSelectorModal(BuildContext context, AddressService addressService) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: CheckoutColors.sheetBackground(context),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Consumer<AddressService>(
            builder: (ctx, addrService, _) {
              final addrs = addrService.addresses;
              final canAdd = addrs.length < 3;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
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
                        context.l10n.selectShippingAddress,
                        style: TextStyle(
                          color: AppTheme.borderColor(context),
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: CheckoutColors.textSecondary(context)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...addrs.map((a) {
                    final isSel = selectedAddress != null &&
                        selectedAddress!['id'].toString() == a['id'].toString();
                    final isDefault = a['is_default'] == true;
                    final labelStr = a['label']?.toString();
                    final addressLineStr = a['address_line'] ?? a['street'] ?? '';
                    final postcodeStr = a['postcode'] ?? '';

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedAddress = a;
                        });
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: CheckoutColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSel ? AppTheme.borderColor(context) : CheckoutColors.unselectedBorder(context),
                            width: isSel ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                              color: isSel ? AppTheme.borderColor(context) : CheckoutColors.unselectedBorder(context),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (labelStr != null && labelStr.isNotEmpty) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          margin: const EdgeInsets.only(right: 6),
                                          decoration: BoxDecoration(
                                            color: AppTheme.borderColor(context).withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.5)),
                                          ),
                                          child: Text(
                                            labelStr.toUpperCase(),
                                            style: TextStyle(
                                              color: AppTheme.borderColor(context),
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (isDefault)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.borderColor(context),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            context.l10n.mainAddress,
                                            style: TextStyle(
                                              color: AppTheme.onAccent(context),
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if ((labelStr != null && labelStr.isNotEmpty) || isDefault)
                                    const SizedBox(height: 4),
                                  if ((a['recipient_name'] ?? '').toString().isNotEmpty)
                                    Text(
                                      '${a['recipient_name']} · ${a['phone'] ?? ''}',
                                      style: TextStyle(color: CheckoutColors.textSecondary(context), fontSize: 12),
                                    ),
                                  Text(
                                    addressLineStr,
                                    style: TextStyle(
                                      color: CheckoutColors.textWhite(context),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${[a['city'], a['state'], postcodeStr].where((part) => part != null && part.toString().trim().isNotEmpty).join(', ')}',
                                    style: TextStyle(
                                      color: CheckoutColors.textSecondary(context),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (canAdd) ...[
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () async {
                        Navigator.pop(ctx);
                        final newAddr = await AddressFormSheet.show(context);
                        if (newAddr != null) {
                          setState(() {
                            selectedAddress = newAddr;
                          });
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: CheckoutColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_circle_outline, color: AppTheme.borderColor(context), size: 20),
                            SizedBox(width: 8),
                            Text(
                              context.l10n.addNewAddress,
                              style: TextStyle(
                                color: AppTheme.borderColor(context),
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSelectedAddressCard(Map<String, dynamic> addr, AddressService addressService) {
    final isDefault = addr['is_default'] == true;
    final labelStr = addr['label']?.toString();
    final addressLineStr = addr['address_line'] ?? addr['street'] ?? '';
    final postcodeStr = addr['postcode'] ?? '';

    return GestureDetector(
      onTap: () => _showAddressSelectorModal(context, addressService),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CheckoutColors.cardBackground(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, color: AppTheme.borderColor(context), size: 18),
                 SizedBox(width: 6),
                 Text(
                  context.l10n.selectedShippingAddress,
                  style: TextStyle(
                    color: AppTheme.borderColor(context),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                if (labelStr != null && labelStr.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor(context).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.5)),
                    ),
                    child: Text(
                      labelStr.toUpperCase(),
                      style: TextStyle(
                        color: AppTheme.borderColor(context),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                if (isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      context.l10n.mainAddress,
                      style: TextStyle(
                        color: AppTheme.onAccent(context),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              addressLineStr,
              style: TextStyle(
                color: CheckoutColors.textWhite(context),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              context.l10n.postcodeWithValue(postcodeStr.toString()),
              style: TextStyle(
                color: CheckoutColors.textSecondary(context),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletBalance = Provider.of<WalletService>(context).balance;
    final double subtotal = widget.items.fold(
      0.0,
      (sum, item) => sum + (item.price * item.quantity),
    );

    final voucherModel = widget.appliedVoucher != null
        ? VoucherModel.fromMap(widget.appliedVoucher!)
        : null;

    double effectiveDeliveryFee = widget.baseDeliveryFee;
    double discount = 0.0;

    if (voucherModel != null && voucherModel.isActive && subtotal >= voucherModel.minSpend) {
      discount = voucherModel.calculateDiscount(subtotal, widget.baseDeliveryFee);
      effectiveDeliveryFee = voucherModel.calculateEffectiveDeliveryFee(widget.baseDeliveryFee);
    }

    final double rawTotal = (subtotal + effectiveDeliveryFee) - discount;
    final double finalTotal = rawTotal < 0 ? 0.0 : rawTotal;

    return Consumer<AddressService>(
      builder: (context, addressService, child) {
        final addresses = addressService.addresses;

        // Auto-select address logic:
        if (addresses.isNotEmpty) {
          if (selectedAddress == null) {
            selectedAddress = addressService.defaultAddress ?? addresses.first;
          } else {
            // Keep selected address updated if modified in service
            final matching = addresses.firstWhere(
              (a) => a['id'].toString() == selectedAddress!['id'].toString(),
              orElse: () => addressService.defaultAddress ?? addresses.first,
            );
            selectedAddress = matching;
          }
        } else {
          selectedAddress = null;
        }

        final bool hasValidAddress = selectedAddress != null &&
            (selectedAddress!['address_line'] ?? selectedAddress!['street'] ?? '')
                .toString()
                .trim()
                .isNotEmpty;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          decoration: BoxDecoration(
            color: CheckoutColors.sheetBackground(context),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: CheckoutColors.textWhite(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: CheckoutColors.textSecondary(context)),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Divider(color: CheckoutColors.dividerColor(context), height: 1),

              // Scrollable Content Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product Cards
                      ...widget.items.map((item) => _buildProductCard(item)),
                      const SizedBox(height: 16),

                      // Shipping Address Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                           Text(
                            context.l10n.shippingAddress,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.borderColor(context),
                              fontSize: 15,
                            ),
                          ),
                          if (addresses.isNotEmpty)
                            InkWell(
                              onTap: () => _showAddressSelectorModal(context, addressService),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                child: Text(
                                  context.l10n.change,
                                  style: TextStyle(
                                    color: AppTheme.borderColor(context),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (addresses.isEmpty)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: CheckoutColors.cardBackground(context),
                              side: BorderSide(color: AppTheme.borderColor(context), width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: Icon(Icons.add_location_alt_outlined, color: AppTheme.borderColor(context)),
                            label: Text(
                              context.l10n.addShippingAddress,
                              style: TextStyle(
                                color: AppTheme.borderColor(context),
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            onPressed: () async {
                              final newAddr = await AddressFormSheet.show(context);
                              if (newAddr != null) {
                                setState(() {
                                  selectedAddress = newAddr;
                                });
                              }
                            },
                          ),
                        )
                      else if (selectedAddress != null)
                        _buildSelectedAddressCard(selectedAddress!, addressService),

                      const SizedBox(height: 16),

                      // Member Voucher Tile
                      _buildVoucherCard(subtotal, discount, voucherModel),
                      const SizedBox(height: 16),

                      // Payment Method Section
                       Text(
                        context.l10n.paymentMethod,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.borderColor(context),
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...widget.paymentOptions.map((opt) => _buildPaymentOptionCard(opt)),
                      const SizedBox(height: 16),

                      // Order Breakdown Summary Card
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CheckoutColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          context.l10n.walletBalanceStatus(walletBalance.toStringAsFixed(2), walletBalance >= finalTotal ? context.l10n.walletSufficient : context.l10n.walletInsufficient),
                          style: TextStyle(color: CheckoutColors.textWhite(context), fontWeight: FontWeight.w600),
                        ),
                      ),
                      _buildOrderSummaryCard(subtotal, effectiveDeliveryFee, discount, finalTotal),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Pinned Confirm Button
              Container(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 12,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                decoration: BoxDecoration(
                  color: CheckoutColors.sheetBackground(context),
                  border: Border(
                    top: BorderSide(color: CheckoutColors.dividerColor(context), width: 1),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!hasValidAddress)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          context.l10n.addShippingAddressToContinue,
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: hasValidAddress
                              ? CheckoutColors.buttonBackground(context)
                              : Color(0xFF333333),
                          foregroundColor: hasValidAddress
                              ? CheckoutColors.buttonText(context)
                              : Colors.grey[500],
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: hasValidAddress
                            ? () {
                                widget.onConfirm(
                                  selectedAddress!,
                                  selectedPaymentMethod,
                                  finalTotal,
                                  effectiveDeliveryFee,
                                  discount,
                                );
                              }
                            : null,
                        child: Text(
                          hasValidAddress ? context.l10n.confirmAndPlaceOrder : context.l10n.addAddressToContinue,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: hasValidAddress ? CheckoutColors.buttonText(context) : Colors.grey[500],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductCard(CheckoutItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CheckoutColors.cardBackground(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context), width: 1),
      ),
      child: Row(
        children: [
          if (item.image != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: buildProductImage(item.image, width: 60, height: 60),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    color: CheckoutColors.textWhite(context),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.subtitle != null && item.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle!,
                    style: TextStyle(
                      color: CheckoutColors.textSecondary(context),
                      fontSize: 12,
                    ),
                  ),
                ],
                 SizedBox(height: 4),
                Text(
                  'RM ${(item.price * item.quantity).toStringAsFixed(2)}',
                  style: TextStyle(
                    color: AppTheme.borderColor(context),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherCard(double subtotal, double discount, VoucherModel? voucherModel) {
    return GestureDetector(
      onTap: widget.onTapVoucher,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CheckoutColors.cardBackground(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
        ),
        child: Row(
          children: [
            Icon(Icons.confirmation_number_outlined, color: AppTheme.borderColor(context), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: widget.appliedVoucher != null && voucherModel != null
                  ? Row(
                      children: [
                        Text(
                          context.l10n.voucherLabel,
                          style: TextStyle(color: CheckoutColors.textWhite(context), fontSize: 13),
                        ),
                        Text(
                          '${voucherModel.code} ',
                          style: TextStyle(
                            color: AppTheme.borderColor(context),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          voucherModel.discountType == VoucherType.freeShipping
                              ? context.l10n.freeShipping
                              : (voucherModel.discountType == VoucherType.service
                                  ? getLocalizedVoucherDiscountLabel(widget.appliedVoucher!, context)
                                  : '(-RM ${discount.toStringAsFixed(2)})'),
                          style: TextStyle(
                            color: CheckoutColors.successGreen(context),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      subtotal >= 100
                          ? context.l10n.voucherAvailable
                          : context.l10n.applyVoucherOrRewards,
                      style: TextStyle(
                        color: subtotal >= 100 ? AppTheme.borderColor(context) : CheckoutColors.textSecondary(context),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
            Icon(Icons.chevron_right, color: AppTheme.borderColor(context), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOptionCard(PaymentOption opt) {
    final isSel = selectedPaymentMethod == opt.value;
    return GestureDetector(
      onTap: () => setState(() => selectedPaymentMethod = opt.value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CheckoutColors.cardBackground(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSel ? AppTheme.borderColor(context) : CheckoutColors.unselectedBorder(context),
            width: isSel ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSel ? AppTheme.borderColor(context) : CheckoutColors.unselectedBorder(context),
              size: 20,
            ),
             SizedBox(width: 12),
            Icon(
              opt.icon,
              color: isSel ? AppTheme.borderColor(context) : CheckoutColors.unselectedBorder(context),
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    opt.title,
                    style: TextStyle(
                      color: CheckoutColors.textWhite(context),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    opt.subtitle,
                    style: TextStyle(
                      color: CheckoutColors.textSecondary(context),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummaryCard(
    double subtotal,
    double effectiveDeliveryFee,
    double discount,
    double finalTotal,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CheckoutColors.cardBackground(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context), width: 1),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.l10n.subtotalBreakdown(widget.items.length, widget.items.fold<int>(0, (sum, item) => sum + item.quantity)),
                  style: TextStyle(color: CheckoutColors.textSecondary(context), fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    'RM ${subtotal.toStringAsFixed(2)}',
                    style: TextStyle(color: CheckoutColors.textWhite(context), fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.l10n.deliveryAndInstallation,
                  style: TextStyle(color: CheckoutColors.textSecondary(context), fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    effectiveDeliveryFee == 0 ? context.l10n.freeDelivery.toUpperCase() : 'RM ${widget.baseDeliveryFee.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: effectiveDeliveryFee == 0 ? CheckoutColors.successGreen(context) : CheckoutColors.textWhite(context),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (discount > 0) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    context.l10n.voucherDiscount(widget.appliedVoucher!['code'].toString()),
                    style: TextStyle(color: AppTheme.borderColor(context), fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '- RM ${discount.toStringAsFixed(2)}',
                      style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
          Divider(height: 20, color: CheckoutColors.dividerColor(context)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.l10n.totalAmountToPayLabel,
                  style: TextStyle(
                    color: CheckoutColors.textWhite(context),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    'RM ${finalTotal.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: AppTheme.borderColor(context),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
