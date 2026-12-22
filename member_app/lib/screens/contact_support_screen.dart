import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/l10n_extension.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';
import 'messages_screen.dart';

class ContactSupportScreen extends StatefulWidget {
  final String? orderNumber;

  const ContactSupportScreen({super.key, this.orderNumber});

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  String? _selectedTopic;
  bool _isLoading = false;

  final List<String> _topics = [
    'Order Issue',
    'Delivery & Shipping',
    'Payment & Refund',
    'Product Quality',
    'Account & Login',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.orderNumber != null && widget.orderNumber!.isNotEmpty) {
      _selectedTopic = 'Order Issue';
      _subjectController.text = 'Inquiry regarding order #${widget.orderNumber}';
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendSupportMessage() async {
    if (_selectedTopic == null) {
      TopToast.show(context, 'Please select a support topic', type: ToastType.warning);
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    if (!authService.isLoggedIn || authService.userId <= 0) {
      TopToast.show(context, 'Please login first to contact support', type: ToastType.warning);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final subject = _subjectController.text.trim();
      final body = _messageController.text.trim();
      final orderRef = widget.orderNumber != null ? 'Order #${widget.orderNumber}' : 'N/A';

      final formattedMessage = '📌 Topic: $_selectedTopic\n'
          '📝 Subject: $subject\n'
          '📦 Order Reference: $orderRef\n\n'
          '$body';

      final apiService = ApiService();
      final res = await apiService.sendMessageForThread(
        senderId: authService.userId,
        threadUserId: authService.userId,
        message: formattedMessage,
        senderRole: 'member',
      );

      if (!mounted) return;

      if (res['success'] == true) {
        TopToast.show(
          context,
          'Support message sent successfully! We will reply within 24 hours.',
          type: ToastType.success
        );

        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.card(context),
            title: Text('Support Ticket Created', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
            content: const Text(
              'Your support request has been submitted. You can view replies in the Live Support Chat.',
              style: TextStyle(color: Colors.white, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('OK', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.borderColor(context), foregroundColor: AppTheme.onAccent(context)),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MessagesScreen()),
                  );
                },
                child: const Text('Open Chat', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      } else {
        TopToast.show(context, res['message'] ?? 'Failed to send support message', type: ToastType.error);
      }
    } catch (e) {
      if (mounted) {
        TopToast.show(context, 'Error: $e', type: ToastType.error);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(
          context.l10n.contactSupport,
          style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.orderNumber != null && widget.orderNumber!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor(context).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long_rounded, color: AppTheme.borderColor(context), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Regarding Order',
                              style: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Order #${widget.orderNumber}',
                              style: TextStyle(color: AppTheme.text(context), fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
              Text(
                'How can we help you today?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
              ),
              const SizedBox(height: 8),
              Text(
                'Select a topic below and provide details. Our support team typically replies within 24 hours.',
                style: TextStyle(color: AppTheme.subtext(context), fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 20),
              Text(
                'Select Topic *',
                style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _topics.map((topic) {
                  final isSelected = _selectedTopic == topic;
                  return ChoiceChip(
                    label: Text(topic),
                    selected: isSelected,
                    selectedColor: AppTheme.borderColor(context),
                    backgroundColor: AppTheme.card(context),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : AppTheme.text(context),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.3),
                      ),
                    ),
                    onSelected: (selected) {
                      setState(() {
                        _selectedTopic = selected ? topic : null;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Text(
                'Subject *',
                style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _subjectController,
                style: TextStyle(color: AppTheme.text(context)),
                decoration: InputDecoration(
                  hintText: 'e.g., Issue with delivery date or item condition',
                  hintStyle: TextStyle(color: AppTheme.subtext(context)),
                  filled: true,
                  fillColor: AppTheme.card(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context), width: 2),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a subject';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Message Details *',
                    style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _messageController,
                    builder: (context, value, child) {
                      final count = value.text.length;
                      return Text(
                        '$count / 500',
                        style: TextStyle(
                          color: count > 500 ? Theme.of(context).colorScheme.error : AppTheme.subtext(context),
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _messageController,
                maxLines: 6,
                maxLength: 500,
                style: TextStyle(color: AppTheme.text(context)),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Describe your issue in detail so we can assist you quickly...',
                  hintStyle: TextStyle(color: AppTheme.subtext(context)),
                  filled: true,
                  fillColor: AppTheme.card(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor(context), width: 2),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your message details';
                  }
                  if (val.trim().length < 10) {
                    return 'Please provide at least 10 characters';
                  }
                  if (val.trim().length > 500) {
                    return 'Message cannot exceed 500 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.borderColor(context),
                    foregroundColor: AppTheme.onAccent(context),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                  onPressed: _isLoading ? null : _sendSupportMessage,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5),
                        )
                      : const Text(
                          'Send Support Message',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}