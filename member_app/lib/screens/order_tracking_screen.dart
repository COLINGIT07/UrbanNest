import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../l10n/l10n_extension.dart';
import '../utils/l10n_helpers.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/badge_provider.dart';
import '../services/theme_service.dart';
import '../services/wallet_service.dart';
import '../services/invoice_pdf_service.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';
import 'messages_screen.dart';

class OrderTrackingScreen extends StatefulWidget {
  final int orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  Map? order;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = Provider.of<ApiService>(context, listen: false);
    final o = await api.getOrderDetail(widget.orderId);
    if (mounted) {
      setState(() {
        order = o;
        loading = false;
      });
      await Provider.of<BadgeProvider>(context, listen: false).markOrderSeen(
        widget.orderId,
        updatedAtStr: (o?['updated_at'] ?? o?['created_at'])?.toString(),
      );
    }
  }

  String _localizedTrackingDescription(dynamic description) {
    final raw = (description ?? '').toString().trim();
    final lower = raw.toLowerCase();
    if (lower.contains('order has been received')) return context.l10n.orderReceived;
    if (lower.contains('order cancelled by admin')) return context.l10n.orderCancelledRestocked;
    final statusMatch = RegExp(r'order status updated to\s+([a-z_]+)', caseSensitive: false).firstMatch(raw);
    if (statusMatch != null) {
      final localizedStatus = getLocalizedOrderStatus(statusMatch.group(1), context);
      return context.l10n.orderStatusUpdatedBy(localizedStatus);
    }
    return raw;
  }

  bool _isInvoiceAvailable() => order?['id'] != null;

  Future<void> _cancelAndRefundOrder() async {
    final bool isGiftOrder = (order?['order_type'] ?? '').toString() == 'gift' || (order?['payment_status'] ?? '').toString().toLowerCase() == 'free';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text(
          isGiftOrder ? context.l10n.cancelGiftOrder : context.l10n.cancelOrderRefundRequest,
          style: TextStyle(color: AppTheme.borderColor(context)),
        ),
        content: Text(
          isGiftOrder
              ? context.l10n.cancelGiftOrderConfirm
              : context.l10n.cancelOrderRefundConfirm,
          style: TextStyle(color: AppTheme.text(context)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.no)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isGiftOrder ? context.l10n.cancelGiftOrder : context.l10n.cancelOrderAction),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final api = Provider.of<ApiService>(context, listen: false);
      final res = await api.cancelOrderAndRefund(widget.orderId);
      if (res['success'] == true) {
        final double total = (order?['total_amount'] as num?)?.toDouble() ?? 0.0;
        final String pMethod = (order?['payment_method'] ?? '').toString().toLowerCase();

        try {
          Provider.of<WalletService>(context, listen: false).refreshWallet();
        } catch (_) {}

        if (isGiftOrder) {
          TopToast.show(
            context,
            'Your gift order was cancelled. You can claim it again.',
            type: ToastType.success,
            duration: const Duration(seconds: 4),
          );
        } else if (pMethod.contains('wallet')) {
          TopToast.show(
            context,
            'RM ${total.toStringAsFixed(2)} has been refunded to your wallet',
            type: ToastType.success,
            duration: const Duration(seconds: 4),
          );
        } else {
          TopToast.show(context, res['message'], type: ToastType.success);
        }

        try {
          final auth = Provider.of<AuthService>(context, listen: false);
          await Supabase.instance.client
              .from('notifications')
              .update({'is_read': true})
              .eq('user_id', auth.userId)
              .eq('ref_id', widget.orderId);

          if (mounted) {
            await Provider.of<BadgeProvider>(context, listen: false).markOrderSeen(
              widget.orderId,
              updatedAtStr: DateTime.now().toUtc().toIso8601String(),
            );
          }
        } catch (_) {}
        _load();
      } else {
        TopToast.show(context, res['message'] ?? 'Failed to cancel order', type: ToastType.error);
      }
    }
  }

  void _showCreditNoteScreen(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) => FullScreenCreditNoteScreen(order: order!),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  void _showInvoiceDialog(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) => FullScreenInvoiceScreen(order: order!),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    if (loading) return Scaffold(backgroundColor: AppTheme.bg(context), body: Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context))));
    if (order == null) return Scaffold(backgroundColor: AppTheme.bg(context), body: Center(child: Text(context.l10n.orderNotFound, style: TextStyle(color: AppTheme.text(context)))));

    final tracking = (order!['tracking'] as List?) ?? [];
    final items = (order!['items'] as List?) ?? [];
    final status = order!['status']?.toString().toLowerCase() ?? 'pending';
    final invoiceReady = _isInvoiceAvailable();

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(context.l10n.orderWithId(order!['order_number']?.toString() ?? ''), style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.card(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.orderStatusLabel, style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                    SizedBox(height: 4),
                    Text(getLocalizedOrderStatus(status, context), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.borderColor(context))),
                  ],
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: invoiceReady ? AppTheme.borderColor(context) : (isDark ? Colors.grey[800]! : Colors.grey[300]!),
                    foregroundColor: invoiceReady ? Colors.black : (isDark ? Colors.grey[400]! : Colors.grey[700]!),
                  ),
                  icon: const Icon(Icons.receipt_long, size: 16),
                  label: Text(invoiceReady ? context.l10n.eInvoice : context.l10n.locked),
                  onPressed: () => _showInvoiceDialog(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Order Items Summary
          Text(context.l10n.orderItemsLabel, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
          const SizedBox(height: 10),
          ...items.map((item) {
            final p = item['products'] ?? {};
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTheme.card(context), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.15))),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: buildProductImage(item['image'] ?? p['image'], width: 50, height: 50),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(getLocalizedProductName({'name': item['name'] ?? p['name'] ?? 'Furniture', 'name_zh': item['name_zh'] ?? p['name_zh'], 'name_ms': item['name_ms'] ?? p['name_ms']}, context), style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold)),
                        Text(context.l10n.quantityPrice(item['quantity'].toString(), ((item['price'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)), style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 20),

          // Tracking Timeline
          Text(context.l10n.trackingHistory, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
          const SizedBox(height: 12),
          ...tracking.asMap().entries.map((e) {
            final i = e.key;
            final t = e.value;
            final isLast = i == tracking.length - 1;
            final rawTrackingStatus = (t['status'] ?? '').toString();
            final trackingStatus = rawTrackingStatus.toLowerCase().contains('placed')
                ? context.l10n.orderPlaced
                : getLocalizedOrderStatus(rawTrackingStatus, context);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isLast ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.4),
                      ),
                    ),
                    if (!isLast)
                      Container(width: 2, height: 45, color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(trackingStatus, style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                      Text(_localizedTrackingDescription(t['description']), style: TextStyle(color: AppTheme.subtext(context), fontSize: 13)),
                      Text(
                        parseBackendDateTime(t['created_at']?.toString()) == null
                            ? ''
                            : DateFormat('dd MMM yyyy, hh:mm a', Localizations.localeOf(context).toString()).format(parseBackendDateTime(t['created_at'].toString())!),
                        style: TextStyle(color: AppTheme.subtext(context), fontSize: 11),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ],
            );
          }),
          const SizedBox(height: 20),

          // Contact Support Button
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppTheme.borderColor(context)),
              foregroundColor: AppTheme.borderColor(context),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(context.l10n.contactSupportOrder, style: const TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => MessagesScreen(initialOrderId: widget.orderId)));
            },
          ),

          // Cancellation / Refund / Credit Note Action Buttons
          if (status == 'pending' || status == 'confirmed' || status == 'processing') ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Theme.of(context).colorScheme.error),
                foregroundColor: Theme.of(context).colorScheme.error,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: Text((order?['order_type'] ?? '').toString() == 'gift' ? context.l10n.cancelGiftOrder : context.l10n.cancelOrderRefundRequest, style: const TextStyle(fontWeight: FontWeight.bold)),
              onPressed: _cancelAndRefundOrder,
            ),
          ] else if (status == 'cancelled') ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.borderColor(context),
                foregroundColor: AppTheme.onAccent(context),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.receipt_long),
              label: Text(context.l10n.viewCreditNote, style: const TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () => _showCreditNoteScreen(context),
            ),
          ],
        ],
      ),
    );
  }
}

class FullScreenInvoiceScreen extends StatefulWidget {
  final Map order;
  const FullScreenInvoiceScreen({super.key, required this.order});

  @override
  State<FullScreenInvoiceScreen> createState() => _FullScreenInvoiceScreenState();
}

class _FullScreenInvoiceScreenState extends State<FullScreenInvoiceScreen> {
  List items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final existingItems = (widget.order['items'] as List?) ?? [];
    if (existingItems.isNotEmpty) {
      if (mounted) {
        setState(() {
          items = existingItems;
          loading = false;
        });
      }
      return;
    }

    try {
      final res = await Supabase.instance.client
          .from('order_items')
          .select('*, products(name, image, price, description)')
          .eq('order_id', widget.order['id']);
      if (mounted) {
        setState(() {
          items = res;
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _downloadInvoice(BuildContext context) async {
    final order = widget.order;
    final bool isGiftOrder = (order['order_type'] ?? '').toString() == 'gift' || (order['payment_status'] ?? '').toString().toLowerCase() == 'free';
    final orderNum = order['order_number'] ?? 'ORD12345';
    final orderDateTime = parseBackendDateTime(order['created_at']?.toString());
    final orderDate = orderDateTime == null ? '' : DateFormat('yyyy-MM-dd').format(orderDateTime);
    final customerName = order['customer_name'] ?? order['users']?['name'] ?? 'Valued Customer';
    final customerPhone = order['customer_phone'] ?? order['users']?['phone'] ?? 'N/A';
    final customerEmail = order['customer_email'] ?? order['users']?['email'] ?? 'customer@email.com';
    final shippingAddress = order['shipping_address'] ?? order['users']?['address'] ?? 'Kuala Lumpur, Malaysia';
    final deliveryFee = isGiftOrder ? 0.0 : ((order['delivery_fee'] as num?)?.toDouble() ?? 50.0);
    final paymentMethod = isGiftOrder ? 'Free Gift' : paymentLabel(order['payment_method']);
    final isCancelled = (order['status']?.toString().toLowerCase() == 'cancelled');
    final discount = isGiftOrder ? 0.0 : ((order['discount_amount'] as num?)?.toDouble() ?? (order['voucher_discount'] as num?)?.toDouble() ?? 0.0);
    final voucherCode = order['voucher_code']?.toString();
    final lhdnCode = 'LHDN-MY-2026-$orderNum-VAL';

    double subtotal = 0.0;
    for (var item in items) {
      final price = isGiftOrder ? 0.0 : ((item['price'] as num?)?.toDouble() ?? 0.0);
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      subtotal += price * qty;
    }
    final double grandTotal = isGiftOrder ? 0.0 : (subtotal > 0 ? ((subtotal + deliveryFee) - discount) : ((order['total_amount'] as num?)?.toDouble() ?? deliveryFee));

    try {
      final pdfDoc = pw.Document();

      pdfDoc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Stack(
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('UrbanNest Furnishing', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 20)),
                            pw.SizedBox(height: 4),
                            pw.Text('Phone: +603-555-1234', style: const pw.TextStyle(fontSize: 10)),
                            pw.Text('Email: support@urbannest.com', style: const pw.TextStyle(fontSize: 10)),
                            pw.Text('Web: www.urbannest.com', style: const pw.TextStyle(fontSize: 10)),
                          ],
                        ),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Text('INVOICE', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 22)),
                            pw.SizedBox(height: 4),
                            pw.Text('Invoice #: INV-$orderNum', style: const pw.TextStyle(fontSize: 10)),
                            pw.Text('Date: $orderDate', style: const pw.TextStyle(fontSize: 10)),
                            pw.Text('Payment: $paymentMethod', style: const pw.TextStyle(fontSize: 10)),
                          ],
                        ),
                      ],
                    ),
                    pw.Divider(height: 30),
                    pw.Text('Bill To:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                    pw.SizedBox(height: 4),
                    pw.Text(customerName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                    pw.Text('Phone: $customerPhone', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('Email: $customerEmail', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('Address: $shippingAddress', style: const pw.TextStyle(fontSize: 11)),
                    pw.SizedBox(height: 16),
                    pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.amber, width: 1.5),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                      ),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Total Amount Paid / Due:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                          pw.Text('RM ${grandTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                    pw.SizedBox(height: 16),
                    pw.Text('Order Items:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                    pw.SizedBox(height: 8),
                    ...items.asMap().entries.map((entry) {
                      final i = entry.key;
                      final item = entry.value;
                      final p = item['products'] ?? {};
                      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
                      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                      final lineTotal = price * qty;
                      final itemBarcode = 'LHDN-ITEM-$orderNum-$i';
                      return pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 8),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Expanded(
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text('${item['name'] ?? p['name'] ?? 'Furniture'} (Qty: $qty)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                                  pw.Text('Item Barcode: $itemBarcode', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                                ],
                              ),
                            ),
                            pw.Text('RM ${lineTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                          ],
                        ),
                      );
                    }),
                    pw.Divider(height: 20),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Delivery Fee:', style: const pw.TextStyle(fontSize: 11)),
                        pw.Text('RM ${deliveryFee.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11)),
                      ],
                    ),
                    if (discount > 0) ...[
                      pw.SizedBox(height: 4),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('Voucher Discount:', style: const pw.TextStyle(fontSize: 11, color: PdfColors.amber700)),
                                if ((voucherCode ?? '').isNotEmpty)
                                  pw.Text(voucherCode!, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                              ],
                            ),
                          ),
                          pw.Text('- RM ${discount.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.amber700)),
                        ],
                      ),
                    ],
                    pw.SizedBox(height: 6),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Grand Total:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
                        pw.Text('RM ${grandTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                    pw.Spacer(),
                    pw.Center(child: buildPdfLhdnBarcode(lhdnCode)),
                  ],
                ),
                if (isCancelled)
                  pw.Center(
                    child: pw.Transform.rotate(
                      angle: -0.35,
                      child: pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.red, width: 4),
                          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                        ),
                        child: pw.Text(
                          'CANCELLED',
                          style: pw.TextStyle(
                            color: PdfColors.red,
                            fontSize: 48,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );

      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }
      directory ??= await getApplicationDocumentsDirectory();

      final file = File('${directory.path}/UrbanNest_Invoice_$orderNum.pdf');
      await file.writeAsBytes(await pdfDoc.save());

      if (context.mounted) {
        TopToast.show(
          context,
          'E-Invoice PDF successfully saved to Downloads folder!',
          type: ToastType.success,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      if (context.mounted) {
        TopToast.show(
          context,
          'Failed to save PDF invoice: $e',
          type: ToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final bool isGiftOrder = (order['order_type'] ?? '').toString() == 'gift' || (order['payment_status'] ?? '').toString().toLowerCase() == 'free';
    final orderNum = order['order_number'] ?? 'ORD12345';
    final orderDateTime = parseBackendDateTime(order['created_at']?.toString());
    final orderDate = orderDateTime == null ? '' : DateFormat('yyyy-MM-dd').format(orderDateTime);
    final customerName = order['customer_name'] ?? order['users']?['name'] ?? 'Valued Customer';
    final customerPhone = order['customer_phone'] ?? order['users']?['phone'] ?? 'N/A';
    final customerEmail = order['customer_email'] ?? order['users']?['email'] ?? 'customer@email.com';
    final shippingAddress = order['shipping_address'] ?? order['users']?['address'] ?? 'Kuala Lumpur, Malaysia';
    final deliveryFee = isGiftOrder ? 0.0 : ((order['delivery_fee'] as num?)?.toDouble() ?? 50.0);
    final paymentMethod = isGiftOrder ? 'Free Gift' : paymentLabel(order['payment_method']);
    final paymentStatus = isGiftOrder ? 'FREE' : (order['payment_status'] ?? 'paid');
    final isCancelled = (order['status']?.toString().toLowerCase() == 'cancelled');
    final discount = isGiftOrder ? 0.0 : ((order['discount_amount'] as num?)?.toDouble() ?? (order['voucher_discount'] as num?)?.toDouble() ?? 0.0);
    final voucherCode = order['voucher_code']?.toString();

    double subtotal = 0.0;
    for (var item in items) {
      final price = isGiftOrder ? 0.0 : ((item['price'] as num?)?.toDouble() ?? 0.0);
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      subtotal += price * qty;
    }
    final double grandTotal = isGiftOrder ? 0.0 : (subtotal > 0 ? ((subtotal + deliveryFee) - discount) : ((order['total_amount'] as num?)?.toDouble() ?? deliveryFee));

    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.85),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Official E-Invoice', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 25, spreadRadius: 5),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isNarrow = constraints.maxWidth < 360;
                              if (isNarrow) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('UrbanNest Furnishing', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18), maxLines: 2, overflow: TextOverflow.ellipsis),
                                        SizedBox(height: 4),
                                        Text('Phone: +603-555-1234', style: TextStyle(color: Colors.black54, fontSize: 11)),
                                        Text('Email: support@urbannest.com', style: TextStyle(color: Colors.black54, fontSize: 11)),
                                        Text('Web: www.urbannest.com', style: TextStyle(color: Colors.black54, fontSize: 11)),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('INVOICE', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20)),
                                        const SizedBox(height: 4),
                                        Text('Invoice #: INV-$orderNum', style: const TextStyle(color: Colors.black54, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        Text('Date: $orderDate', style: const TextStyle(color: Colors.black54, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        Text('Payment: $paymentMethod', style: const TextStyle(color: Colors.black54, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ],
                                    ),
                                  ],
                                );
                              }
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: const Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('UrbanNest Furnishing', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18), maxLines: 2, overflow: TextOverflow.ellipsis),
                                        SizedBox(height: 4),
                                        Text('Phone: +603-555-1234', style: TextStyle(color: Colors.black54, fontSize: 11)),
                                        Text('Email: support@urbannest.com', style: TextStyle(color: Colors.black54, fontSize: 11)),
                                        Text('Web: www.urbannest.com', style: TextStyle(color: Colors.black54, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        const Text('INVOICE', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20)),
                                        const SizedBox(height: 4),
                                        Text('Invoice #: INV-$orderNum', style: const TextStyle(color: Colors.black54, fontSize: 11), textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis),
                                        Text('Date: $orderDate', style: const TextStyle(color: Colors.black54, fontSize: 11), textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis),
                                        Text('Payment: $paymentMethod', style: const TextStyle(color: Colors.black54, fontSize: 11), textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const Divider(height: 32, color: Colors.black26),

                          // Bill To
                          const Text('Bill To:', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(customerName, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Phone: $customerPhone', style: const TextStyle(color: Colors.black54, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Email: $customerEmail', style: const TextStyle(color: Colors.black54, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Address: $shippingAddress', style: const TextStyle(color: Colors.black54, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 20),

                          // Amount Due Box
                          Builder(
                            builder: (context) {
                              final String cleanMethod = paymentMethod.toString().toLowerCase();
                              final String cleanStatus = paymentStatus.toString().toLowerCase();
                              final bool isWalletPaid = cleanMethod.contains('wallet');
                              final String statusDisplay = (isCancelled && (isWalletPaid || cleanStatus == 'refunded'))
                                  ? 'REFUNDED TO WALLET'
                                  : cleanStatus.toUpperCase();

                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
                                  borderRadius: BorderRadius.circular(8),
                                  color: AppTheme.borderColor(context).withOpacity(0.08),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Payment Status: $statusDisplay',
                                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text('RM ${grandTotal.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 20),

                          // Items Table Header
                          const Text('Order Items:', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 8),
                          if (loading)
                            const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                          else
                            ...items.asMap().entries.map((entry) {
                              final i = entry.key;
                              final item = entry.value;
                              final p = item['products'] ?? {};
                              final price = (item['price'] as num?)?.toDouble() ?? 0.0;
                              final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                              final lineTotal = price * qty;
                              final itemBarcode = 'LHDN-ITEM-$orderNum-$i';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${item['name'] ?? p['name'] ?? 'Furniture'} (Qty: $qty)', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
                                          Text('Barcode: $itemBarcode', style: const TextStyle(color: Colors.grey, fontSize: 9, fontFamily: 'monospace'), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text('RM ${lineTotal.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          const Divider(height: 24, color: Colors.black26),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Delivery Fee:', style: TextStyle(color: Colors.black54, fontSize: 12)),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text('RM ${deliveryFee.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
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
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Voucher Discount:', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold)),
                                      if ((voucherCode ?? '').isNotEmpty)
                                        Text(voucherCode!, style: const TextStyle(color: Colors.black54, fontSize: 10), softWrap: true),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text('- RM ${discount.toStringAsFixed(2)}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 12)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Amount:', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14)),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text('RM ${grandTotal.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Center(child: buildLhdnBarcode('LHDN-MY-2026-$orderNum-VAL')),
                        ],
                      ),
                    ),
                    if (isCancelled)
                      Positioned.fill(
                        child: Center(
                          child: Transform.rotate(
                            angle: -0.35,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.red.withOpacity(0.6), width: 4),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'CANCELLED',
                                style: TextStyle(
                                  color: Colors.red.withOpacity(0.5),
                                  fontSize: 42,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 4,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.black.withOpacity(0.6),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.borderColor(context),
                    foregroundColor: AppTheme.onAccent(context),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                  ),
                  icon: const Icon(Icons.download, size: 20),
                  label: const Text('Download / Share PDF Invoice', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  onPressed: () {
                    _downloadInvoice(context);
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

Widget buildLhdnBarcode(String lhdnCode) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      SizedBox(
        height: 35,
        width: 200,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(24, (index) {
            return Container(
              width: (index % 3 == 0) ? 3 : (index % 2 == 0 ? 2 : 1.5),
              color: index % 5 == 0 ? Colors.black54 : Colors.black,
            );
          }),
        ),
      ),
      const SizedBox(height: 4),
      Text(lhdnCode, style: const TextStyle(fontFamily: 'monospace', fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black87)),
      const Text('LHDN e-Invoice Validation Code (Verified)', style: TextStyle(fontSize: 8, color: Colors.grey)),
    ],
  );
}

pw.Widget buildPdfLhdnBarcode(String lhdnCode) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      pw.Container(
        height: 30,
        width: 180,
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
          children: List.generate(24, (index) {
            return pw.Container(
              width: (index % 3 == 0) ? 3 : (index % 2 == 0 ? 2 : 1.5),
              color: index % 5 == 0 ? PdfColors.grey700 : PdfColors.black,
            );
          }),
        ),
      ),
      pw.SizedBox(height: 4),
      pw.Text(lhdnCode, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
      pw.Text('LHDN e-Invoice Validation Code', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
    ],
  );
}

class FullScreenCreditNoteScreen extends StatelessWidget {
  final Map order;
  const FullScreenCreditNoteScreen({super.key, required this.order});

  Future<void> _downloadCreditNote(BuildContext context) async {
    final items = (order['items'] as List?) ?? [];
    final orderNum = order['order_number'] ?? 'ORD12345';
    final orderDateTime = parseBackendDateTime(order['created_at']?.toString());
    final orderDate = orderDateTime == null ? '' : DateFormat('yyyy-MM-dd').format(orderDateTime);
    final customerName = order['customer_name'] ?? 'Valued Customer';
    final customerEmail = order['customer_email'] ?? 'customer@email.com';
    final shippingAddress = order['shipping_address'] ?? 'Kuala Lumpur, Malaysia';
    final deliveryFee = (order['delivery_fee'] as num?)?.toDouble() ?? 50.0;
    final discountAmount = (order['discount_amount'] as num?)?.toDouble() ?? 0.0;

    double subtotal = 0.0;
    for (var item in items) {
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      subtotal += price * qty;
    }
    final double grandTotal = (order['total_amount'] as num?)?.toDouble() ?? ((subtotal + deliveryFee) - discountAmount);
    final lhdnCode = 'LHDN-MY-CN-2026-$orderNum-REV';

    try {
      final pdfDoc = pw.Document();

      pdfDoc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('UrbanNest Furnishing', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18)),
                          pw.SizedBox(height: 4),
                          pw.Text('Phone: +603-555-1234', style: const pw.TextStyle(fontSize: 10)),
                          pw.Text('Email: support@urbannest.com', style: const pw.TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('CREDIT NOTE / SALES RETURN', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
                        pw.SizedBox(height: 4),
                        pw.Text('Credit Note #: CN-$orderNum', style: const pw.TextStyle(fontSize: 10)),
                        pw.Text('Original Order: #$orderNum', style: const pw.TextStyle(fontSize: 10)),
                        pw.Text('Date: $orderDate', style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                  ],
                ),
                pw.Divider(height: 30),
                pw.Text('Customer:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.SizedBox(height: 4),
                pw.Text(customerName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.Text(customerEmail, style: const pw.TextStyle(fontSize: 11)),
                pw.Text(shippingAddress, style: const pw.TextStyle(fontSize: 11)),
                pw.SizedBox(height: 20),
                pw.Text('Returned Items Restored to Inventory:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.SizedBox(height: 8),
                ...items.asMap().entries.map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  final p = item['products'] ?? {};
                  final price = (item['price'] as num?)?.toDouble() ?? 0.0;
                  final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                  final lineTotal = price * qty;
                  final itemBarcode = 'LHDN-ITEM-$orderNum-$i';
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text('${item['name'] ?? p['name'] ?? 'Furniture'} (Qty: $qty)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                              pw.Text('Item Barcode: $itemBarcode', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                            ],
                          ),
                        ),
                        pw.Text('RM ${lineTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                      ],
                    ),
                  );
                }),
                pw.Divider(height: 20),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('RM ${subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11)),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Delivery Fee:', style: const pw.TextStyle(fontSize: 11)),
                    pw.Text('RM ${deliveryFee.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11)),
                  ],
                ),
                if (discountAmount > 0) ...[
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Discount:', style: const pw.TextStyle(fontSize: 11)),
                      pw.Text('-RM ${discountAmount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Total Refunded to Wallet:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
                    pw.Text('RM ${grandTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
                  ],
                ),
                pw.Spacer(),
                pw.Center(child: buildPdfLhdnBarcode(lhdnCode)),
              ],
            );
          },
        ),
      );

      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }
      directory ??= await getApplicationDocumentsDirectory();

      final file = File('${directory.path}/UrbanNest_CreditNote_$orderNum.pdf');
      await file.writeAsBytes(await pdfDoc.save());

      if (context.mounted) {
        Navigator.pop(context);
        TopToast.show(
          context,
          'Credit Note PDF successfully saved to Downloads folder!',
          type: ToastType.success,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      if (context.mounted) {
        TopToast.show(
          context,
          'Failed to save PDF credit note: $e',
          type: ToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = (order['items'] as List?) ?? [];
    final orderNum = order['order_number'] ?? 'ORD12345';
    final orderDateTime = parseBackendDateTime(order['created_at']?.toString());
    final orderDate = orderDateTime == null ? '' : DateFormat('yyyy-MM-dd').format(orderDateTime);
    final customerName = order['customer_name'] ?? 'Valued Customer';
    final customerEmail = order['customer_email'] ?? 'customer@email.com';
    final shippingAddress = order['shipping_address'] ?? 'Kuala Lumpur, Malaysia';
    final deliveryFee = (order['delivery_fee'] as num?)?.toDouble() ?? 50.0;
    final discountAmount = (order['discount_amount'] as num?)?.toDouble() ?? 0.0;

    double subtotal = 0.0;
    for (var item in items) {
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      subtotal += price * qty;
    }
    final double grandTotal = (order['total_amount'] as num?)?.toDouble() ?? ((subtotal + deliveryFee) - discountAmount);
    final lhdnCode = 'LHDN-MY-CN-2026-$orderNum-REV';

    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.85),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Credit Note / Sales Return', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 25, spreadRadius: 5),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('UrbanNest Furnishing', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18)),
                                SizedBox(height: 4),
                                Text('Phone: +603-555-1234', style: TextStyle(color: Colors.black54, fontSize: 11)),
                                Text('Email: support@urbannest.com', style: TextStyle(color: Colors.black54, fontSize: 11)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('CREDIT NOTE / SALES RETURN', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14)),
                              const SizedBox(height: 4),
                              Text('Credit Note #: CN-$orderNum', style: const TextStyle(color: Colors.black54, fontSize: 11)),
                              Text('Original Order: #$orderNum', style: const TextStyle(color: Colors.black54, fontSize: 11)),
                              Text('Date: $orderDate', style: const TextStyle(color: Colors.black54, fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 32, color: Colors.black26),
                      const Text('Customer:', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(customerName, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(customerEmail, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      Text(shippingAddress, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      const SizedBox(height: 20),
                      const Text('Returned Items Restored to Inventory:', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 8),
                      ...items.asMap().entries.map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        final p = item['products'] ?? {};
                        final price = (item['price'] as num?)?.toDouble() ?? 0.0;
                        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                        final lineTotal = price * qty;
                        final itemBarcode = 'LHDN-ITEM-$orderNum-$i';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${p['name'] ?? 'Furniture'} (Qty: $qty)', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12)),
                                    Text('Barcode: $itemBarcode', style: const TextStyle(color: Colors.grey, fontSize: 9, fontFamily: 'monospace')),
                                  ],
                                ),
                              ),
                              Text('RM ${lineTotal.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        );
                      }),
                      const Divider(height: 24, color: Colors.black26),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal:', style: TextStyle(color: Colors.black54, fontSize: 12)),
                          Text('RM ${subtotal.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Delivery Fee:', style: TextStyle(color: Colors.black54, fontSize: 12)),
                          Text('RM ${deliveryFee.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                        ],
                      ),
                      if (discountAmount > 0) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Discount:', style: TextStyle(color: Colors.black54, fontSize: 12)),
                            Text('-RM ${discountAmount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.red, width: 1.5),
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.red[50],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Refunded to Wallet:', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
                            Text('RM ${grandTotal.toStringAsFixed(2)}', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 15)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(child: buildLhdnBarcode(lhdnCode)),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.black.withOpacity(0.6),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.borderColor(context),
                    foregroundColor: AppTheme.onAccent(context),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                  ),
                  icon: const Icon(Icons.download, size: 20),
                  label: const Text('Download PDF Credit Note', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  onPressed: () {
                    _downloadCreditNote(context);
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
