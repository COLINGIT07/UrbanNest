import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/l10n_extension.dart';
import '../utils/l10n_helpers.dart';
import '../services/auth_service.dart';
import '../services/badge_provider.dart';
import '../utils/constants.dart';
import '../utils/app_toast.dart';
import 'order_tracking_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn || auth.userId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final res = await _client
          .from('notifications')
          .select()
          .or('user_id.eq.${auth.userId},user_id.is.null')
          .order('created_at', ascending: false);

      if (res is List) {
        setState(() {
          _notifications = List<Map<String, dynamic>>.from(res);
          _isLoading = false;
        });

        if (mounted) {
          Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
        }
      }
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
      if (mounted) {
        AppToast.show(context, 'Error loading notifications: $e', type: ToastType.error);
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAllAsRead() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn || auth.userId == null) return;

    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', auth.userId!);

      setState(() {
        for (var n in _notifications) {
          n['is_read'] = true;
        }
      });

      if (mounted) {
        Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
        AppToast.show(context, context.l10n.allNotificationsRead, type: ToastType.success);
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context, 'Error marking notifications read: $e', type: ToastType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.card(context),
        elevation: 0,
        title: Text(context.l10n.notifications, style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: AppTheme.borderColor(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_notifications.isNotEmpty)
            TextButton.icon(
              onPressed: _markAllAsRead,
              icon: Icon(Icons.done_all, color: AppTheme.borderColor(context), size: 18),
              label: Text(context.l10n.markAllAsRead, style: TextStyle(color: AppTheme.borderColor(context))),
            ),
        ],
      ),
      body: Container(
        decoration: AppTheme.backgroundDecoration(context),
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
            : _notifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_none, size: 64, color: AppTheme.subtext(context)),
                        SizedBox(height: 16),
                        Text(context.l10n.noNotifications, style: TextStyle(fontSize: 16, color: AppTheme.subtext(context))),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    color: AppTheme.borderColor(context),
                    onRefresh: _fetchNotifications,
                    child: ListView.builder(
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final n = _notifications[index];
                        final isRead = n['is_read'] == true;
                        final rawTitle = (n['title'] ?? 'Notification').toString();
                        final rawBody = (n['body'] ?? '').toString();
                        final type = (n['type'] ?? 'general').toString();
                        var title = rawTitle;
                        var body = rawBody;
                        if (type == 'order') {
                          final orderMatch = RegExp(r'Order\s+(.+?)\s+update', caseSensitive: false).firstMatch(rawTitle);
                          final statusMatch = RegExp(r'now\s+([A-Za-z ]+)\.?', caseSensitive: false).firstMatch(rawBody);
                          if (orderMatch != null) title = context.l10n.orderUpdateWithId(orderMatch.group(1)!.trim());
                          if (statusMatch != null) body = context.l10n.orderStatusBody(getLocalizedOrderStatus(statusMatch.group(1)!.trim(), context));
                        } else if (rawTitle.startsWith('New Promo Voucher:')) {
                          final code = rawTitle.split(':').skip(1).join(':').trim();
                          final amount = RegExp(r'RM\s*([\d,.]+)', caseSensitive: false).firstMatch(rawBody)?.group(1) ?? '';
                          title = context.l10n.newPromoVoucherWithCode(code);
                          if (amount.isNotEmpty) body = context.l10n.promoVoucherBody(code, amount);
                        }
                        final refId = n['ref_id'];
                        final createdAt = n['created_at'] != null ? DateTime.tryParse(n['created_at'])?.toLocal() : null;

                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isRead ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.5),
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.borderColor(context).withOpacity(0.15),
                              child: Icon(
                                type == 'order' ? Icons.receipt_long : Icons.notifications,
                                color: AppTheme.borderColor(context),
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                                      color: AppTheme.text(context),
                                    ),
                                  ),
                                ),
                                if (!isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: AppTheme.borderColor(context),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: 4),
                                Text(body, style: TextStyle(color: AppTheme.subtext(context))),
                                if (createdAt != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '${createdAt.day}/${createdAt.month}/${createdAt.year} ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
                                    style: TextStyle(fontSize: 11, color: AppTheme.subtext(context)),
                                  ),
                                ],
                              ],
                            ),
                            onTap: () async {
                              final notifId = n['id'];
                              if (notifId != null && !isRead) {
                                try {
                                  await _client.from('notifications').update({'is_read': true}).eq('id', notifId);
                                  setState(() => n['is_read'] = true);
                                  if (mounted) {
                                    Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
                                  }
                                } catch (e) {
                                  debugPrint('Error marking single notification read: $e');
                                }
                              }
                              if (type == 'order' && refId != null) {
                                if (mounted) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => OrderTrackingScreen(orderId: (refId as num).toInt()),
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}