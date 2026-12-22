import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/l10n_extension.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class DeliveryCheckScreen extends StatefulWidget {
  const DeliveryCheckScreen({super.key});

  @override
  State<DeliveryCheckScreen> createState() => _DeliveryCheckScreenState();
}

class _DeliveryCheckScreenState extends State<DeliveryCheckScreen> {
  final _postcodeCtrl = TextEditingController();
  Map? result;
  bool loading = false;

  Future<void> _check() async {
    if (_postcodeCtrl.text.trim().isEmpty) return;
    setState(() { loading = true; result = null; });
    final api = Provider.of<ApiService>(context, listen: false);
    final res = await api.checkDelivery(_postcodeCtrl.text.trim());
    setState(() {
      result = res;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.checkDelivery, style: TextStyle(color: AppTheme.borderColor(context))),
        leading: IconButton(icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)), onPressed: () => Navigator.pop(context)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.local_shipping_outlined, size: 48, color: AppTheme.borderColor(context)),
            const SizedBox(height: 16),
            Text(context.l10n.checkDelivery, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(context.l10n.enterPostcodeToCheck, style: TextStyle(color: Colors.grey[500])),
            const SizedBox(height: 28),

            TextField(
              controller: _postcodeCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: '${context.l10n.postcode} (e.g. 55100)',
                prefixIcon: const Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : _check,
                child: loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Text(context.l10n.search),
              ),
            ),

            if (result != null) ...[
              const SizedBox(height: 32),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: result!['available'] == true ? Color(0xFF4CAF50) : Theme.of(context).colorScheme.error,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      result!['available'] == true ? Icons.check_circle : Icons.cancel,
                      color: result!['available'] == true ? Color(0xFF4CAF50) : Theme.of(context).colorScheme.error,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      result!['message'] ?? '',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                    if (result!['available'] == true) ...[
                      const SizedBox(height: 12),
                      Text('Area: ${result!['area']}', style: TextStyle(color: Colors.grey[400])),
                      Text('Delivery Fee: RM ${result!['delivery_fee']}', style: TextStyle(color: Colors.grey[400])),
                      Text('Estimated: ${result!['estimated_days']}', style: TextStyle(color: Colors.grey[400])),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}