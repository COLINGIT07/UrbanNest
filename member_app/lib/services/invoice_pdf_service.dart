import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:open_filex/open_filex.dart';
import '../utils/constants.dart';
import '../utils/app_toast.dart';

class InvoicePdfService {
  static String _getTierName(int rank) {
    switch (rank) {
      case 4:
        return 'Urban Master';
      case 3:
        return 'Urban Pioneer';
      case 2:
        return 'Urban Explorer';
      case 1:
      default:
        return 'Urban Seeker';
    }
  }

  static Future<Uint8List> build({
    required Map<String, dynamic> order,
    List<dynamic>? items,
    Map<String, dynamic>? customer,
  }) async {
    List orderItems = items ?? [];
    if (orderItems.isEmpty && order['id'] != null) {
      try {
        final res = await Supabase.instance.client
            .from('order_items')
            .select('*, products(name, image, price, description, color_name)')
            .eq('order_id', order['id']);
        if (res is List) {
          orderItems = res;
        }
      } catch (e) {
        debugPrint('Error loading items in InvoicePdfService: $e');
      }
    }

    final orderNum = (order['order_number'] ?? 'ORD12345').toString();
    final orderType = (order['order_type'] ?? '').toString().toLowerCase();
    final paymentStatusRaw = (order['payment_status'] ?? '').toString().toLowerCase();
    final paymentMethodRaw = (order['payment_method'] ?? '').toString().toLowerCase();
    final bool isGiftOrder = orderType == 'gift' || paymentStatusRaw == 'free' || paymentMethodRaw == 'free gift';

    final customerName = customer?['name'] ?? order['customer_name'] ?? order['users']?['name'] ?? 'Valued Customer';
    final customerPhone = customer?['phone'] ?? order['customer_phone'] ?? order['users']?['phone'] ?? 'N/A';
    final customerEmail = customer?['email'] ?? order['customer_email'] ?? order['users']?['email'] ?? 'N/A';
    final shippingAddress = customer?['address'] ?? order['shipping_address'] ?? 'Not provided';

    final paymentMethod = isGiftOrder ? 'Free Gift' : paymentLabel(order['payment_method']?.toString());
    final paymentStatus = isGiftOrder ? 'FREE' : (order['payment_status']?.toString().toUpperCase() ?? 'PAID');
    final isCancelled = (order['status']?.toString().toLowerCase() == 'cancelled');

    final tierRank = (order['gift_tier_rank'] as num?)?.toInt() ?? 1;
    final tierName = _getTierName(tierRank);

    final DateTime createdDate = DateTime.tryParse(order['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now();
    final orderDateStr = '${createdDate.year}-${createdDate.month.toString().padLeft(2, '0')}-${createdDate.day.toString().padLeft(2, '0')} ${createdDate.hour.toString().padLeft(2, '0')}:${createdDate.minute.toString().padLeft(2, '0')}';

    final double deliveryFee = isGiftOrder ? 0.0 : ((order['delivery_fee'] as num?)?.toDouble() ?? 0.0);
    final double discount = isGiftOrder ? 0.0 : ((order['discount_amount'] as num?)?.toDouble() ?? (order['voucher_discount'] as num?)?.toDouble() ?? 0.0);
    final String? voucherCode = order['voucher_code']?.toString();

    final List<Map<String, dynamic>> tableItems = [];
    double subtotal = 0.0;

    if (isGiftOrder) {
      String giftName = 'Reward Gift Item';
      if (orderItems.isNotEmpty) {
        final item = orderItems.first;
        final p = item['products'] ?? {};
        giftName = p['name'] ?? item['name'] ?? 'Reward Gift Item';
      }
      tableItems.add({
        'name': '(Free Gift - $tierName Tier) $giftName',
        'qty': 1,
        'unitPrice': 0.0,
        'total': 0.0,
      });
      subtotal = 0.0;
    } else {
      for (var item in orderItems) {
        final p = item['products'] ?? {};
        final name = p['name'] ?? item['name'] ?? 'Furniture Product';
        final color = item['color'] ?? p['color_name'] ?? '';
        final qty = (item['quantity'] as num?)?.toInt() ?? 1;
        final price = (item['price'] as num?)?.toDouble() ?? (p['price'] as num?)?.toDouble() ?? 0.0;
        final total = price * qty;
        subtotal += total;
        tableItems.add({
          'name': color.toString().isNotEmpty ? '$name ($color)' : name,
          'qty': qty,
          'unitPrice': price,
          'total': total,
        });
      }
    }

    final double grandTotal = isGiftOrder ? 0.0 : (subtotal > 0 ? ((subtotal + deliveryFee) - discount) : ((order['total_amount'] as num?)?.toDouble() ?? deliveryFee));

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
        build: (pw.Context context) {
          return pw.Stack(
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Company & Invoice Header
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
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
                          pw.Text('Invoice #: INV-$orderNum', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                          pw.Text('Date: $orderDateStr', style: const pw.TextStyle(fontSize: 10)),
                          pw.Text('Payment: $paymentMethod', style: const pw.TextStyle(fontSize: 10)),
                          pw.Text('Status: $paymentStatus', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: isGiftOrder ? PdfColors.green700 : PdfColors.black)),
                        ],
                      ),
                    ],
                  ),
                  pw.Divider(height: 24, thickness: 1),

                  // Bill To
                  pw.Text('Bill To:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  pw.SizedBox(height: 4),
                  pw.Text(customerName.toString(), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                  pw.Text('Phone: ${customerPhone.toString()}', style: const pw.TextStyle(fontSize: 10)),
                  pw.Text('Email: ${customerEmail.toString()}', style: const pw.TextStyle(fontSize: 10)),
                  pw.Text('Address: ${shippingAddress.toString()}', style: const pw.TextStyle(fontSize: 10)),
                  pw.SizedBox(height: 16),

                  // Total Box
                  pw.Container(
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.amber, width: 1.5),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                      color: PdfColors.amber50,
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Total Amount Paid / Due:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                        pw.Text('RM ${grandTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.amber900)),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 16),

                  // Items Table
                  pw.Text('Order Items:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  pw.SizedBox(height: 8),
                  pw.Table.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.white),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.black),
                    cellStyle: const pw.TextStyle(fontSize: 10),
                    cellAlignment: pw.Alignment.centerLeft,
                    headerAlignments: {
                      0: pw.Alignment.centerLeft,
                      1: pw.Alignment.center,
                      2: pw.Alignment.centerRight,
                      3: pw.Alignment.centerRight,
                    },
                    headers: ['Description', 'Qty', 'Unit Price', 'Line Total'],
                    data: tableItems.map((item) {
                      return [
                        item['name'].toString(),
                        item['qty'].toString(),
                        'RM ${(item['unitPrice'] as double).toStringAsFixed(2)}',
                        'RM ${(item['total'] as double).toStringAsFixed(2)}',
                      ];
                    }).toList(),
                  ),
                  pw.SizedBox(height: 16),

                  // Totals Summary
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.end,
                    children: [
                      pw.Container(
                        width: 220,
                        child: pw.Column(
                          children: [
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 10)),
                                pw.Text('RM ${subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 10)),
                              ],
                            ),
                            pw.SizedBox(height: 4),
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text('Delivery Fee:', style: const pw.TextStyle(fontSize: 10)),
                                pw.Text('RM ${deliveryFee.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 10)),
                              ],
                            ),
                            if (voucherCode?.toUpperCase() == 'PIONEERSHIP') ...[
                              pw.SizedBox(height: 4),
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text('Member Benefit:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.amber800)),
                                  pw.Text('Free Installation & Assembly', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.amber800)),
                                ],
                              ),
                            ],
                            if (discount > 0) ...[
                              pw.SizedBox(height: 4),
                              pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Expanded(
                                  child: pw.Column(
                                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                                    children: [
                                      pw.Text('Discount:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.amber800)),
                                      if ((voucherCode ?? '').isNotEmpty)
                                        pw.Text(voucherCode!, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                                    ],
                                  ),
                                ),
                                pw.Text('- RM ${discount.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.amber800)),
                              ],
                            ),
                            ],
                            pw.Divider(height: 12),
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text('Grand Total:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                                pw.Text('RM ${grandTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  pw.Spacer(),

                  // Barcode & Footer
                  pw.Center(
                    child: pw.Column(
                      children: [
                        pw.BarcodeWidget(
                          barcode: pw.Barcode.code128(),
                          data: 'INV-$orderNum',
                          width: 200,
                          height: 40,
                          drawText: true,
                          textStyle: const pw.TextStyle(fontSize: 8),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text('UrbanNest Official E-Invoice • LHDN Verified Code: LHDN-MY-2026-$orderNum', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                      ],
                    ),
                  ),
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
                          fontSize: 44,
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

    return pdf.save();
  }

  static Future<void> download(
    BuildContext context,
    Map<String, dynamic> order,
    List<dynamic>? items, {
    Map<String, dynamic>? customer,
  }) async {
    final orderNum = (order['order_number'] ?? 'ORD12345').toString();
    try {
      final bytes = await build(order: order, items: items, customer: customer);

      if (kIsWeb) {
        await Printing.sharePdf(bytes: bytes, filename: 'UrbanNest_Invoice_$orderNum.pdf');
        if (context.mounted) {
          AppToast.show(context, 'PDF invoice download initiated.', type: ToastType.success);
        }
      } else {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/UrbanNest_Invoice_$orderNum.pdf');
        await tempFile.writeAsBytes(bytes);

        final params = SaveFileDialogParams(
          sourceFilePath: tempFile.path,
          fileName: 'UrbanNest_Invoice_$orderNum.pdf',
        );
        final filePath = await FlutterFileDialog.saveFile(params: params);

        if (filePath != null && context.mounted) {
          AppToast.show(
            context,
            'Saved to Downloads',
            type: ToastType.success,
            actionLabel: 'Open',
            onAction: () => OpenFilex.open(filePath),
          );
        }
      }
    } catch (e) {
      debugPrint('Invoice download error: $e');
      if (context.mounted) {
        AppToast.show(context, 'Failed to save invoice: $e', type: ToastType.error);
      }
    }
  }

  static Future<void> share(
    BuildContext context,
    Map<String, dynamic> order,
    List<dynamic>? items, {
    Map<String, dynamic>? customer,
  }) async {
    final orderNum = (order['order_number'] ?? 'ORD12345').toString();
    try {
      final bytes = await build(order: order, items: items, customer: customer);
      await Printing.sharePdf(bytes: bytes, filename: 'UrbanNest_Invoice_$orderNum.pdf');
    } catch (e) {
      debugPrint('Invoice share error: $e');
      if (context.mounted) {
        AppToast.show(context, 'Failed to share invoice: $e', type: ToastType.error);
      }
    }
  }
}
