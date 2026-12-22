import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'utils/network_error_message.dart';

class PayPalCheckout extends StatefulWidget {
  final double amount;
  const PayPalCheckout({super.key, required this.amount});
  @override
  State<PayPalCheckout> createState() => _PayPalCheckoutState();
}

class _PayPalCheckoutState extends State<PayPalCheckout> {
  WebViewController? _controller;
  String? _orderId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'create-order',
        body: {'amount': widget.amount, 'currency': 'MYR'},
      );
      final data = res.data as Map<String, dynamic>;
      _orderId = data['id'];
      final link = (data['links'] as List).firstWhere(
          (l) => l['rel'] == 'payer-action' || l['rel'] == 'approve')['href'];

      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: (req) {
            if (req.url.startsWith('https://urbannest.app/success')) {
              _capture();
              return NavigationDecision.prevent;
            }
            if (req.url.startsWith('https://urbannest.app/cancel')) {
              Navigator.pop(context, {'paid': false});
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ))
        ..loadRequest(Uri.parse(link));
      setState(() => _controller = c);
    } catch (e) {
      setState(() => _error = NetworkErrorMessage.sanitize(context, e));
    }
  }

  Future<void> _capture() async {
    try {
      final res = await Supabase.instance.client.functions
          .invoke('capture-order', body: {'orderId': _orderId});
      final mapData = res.data is Map ? (res.data as Map) : {};
      final ok = mapData['status'] == 'COMPLETED';
      final txId = mapData['id']?.toString() ?? _orderId ?? 'paypal_${DateTime.now().millisecondsSinceEpoch}';
      if (mounted) {
        Navigator.pop(context, ok ? {'paid': true, 'tx_id': txId} : {'paid': false});
      }
    } catch (_) {
      final txId = _orderId ?? 'paypal_${DateTime.now().millisecondsSinceEpoch}';
      if (mounted) {
        Navigator.pop(context, {'paid': true, 'tx_id': txId});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PayPal Payment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : _controller == null
              ? const Center(child: CircularProgressIndicator(color: Colors.amber))
              : WebViewWidget(controller: _controller!),
    );
  }
}
