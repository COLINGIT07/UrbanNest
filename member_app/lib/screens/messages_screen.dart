import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../l10n/l10n_extension.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/badge_provider.dart';
import '../utils/constants.dart';
import '../utils/l10n_helpers.dart';
import '../utils/top_toast.dart';
import 'login_screen.dart';

class MessagesScreen extends StatefulWidget {
  final int? initialOrderId;
  final String? initialPreselectText;

  const MessagesScreen({super.key, this.initialOrderId, this.initialPreselectText});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  bool isLoading = true;
  String lastMessageText = '';
  String lastMessageTime = '';
  int unreadCount = 0;
  bool hasOpenedInitial = false;

  @override
  void initState() {
    super.initState();
    _loadSupportThreadStatus();
  }

  Future<void> _loadSupportThreadStatus() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn) {
      if (mounted) setState(() => isLoading = false);
      return;
    }

    try {
      final client = Supabase.instance.client;
      final myId = auth.userId;

      final res = await client
          .from('messages')
          .select('message, created_at, is_read, sender_role, image_url, deleted_for_everyone, hidden_for_member')
          .eq('thread_user_id', myId)
          .eq('hidden_for_member', false)
          .order('created_at', ascending: false);

      if (res is List && res.isNotEmpty) {
        final latest = res[0];
        if (latest['deleted_for_everyone'] == true) {
          lastMessageText = context.l10n.deletedMessage;
        } else if (latest['message'] != null && latest['message'].toString().isNotEmpty) {
          lastMessageText = latest['message'].toString();
        } else if (latest['image_url'] != null && latest['image_url'].toString().isNotEmpty) {
          lastMessageText = context.l10n.photoAttachment;
        } else {
          lastMessageText = context.l10n.tapToStartChatting;
        }
        lastMessageTime = _formatTime(latest['created_at']);
      } else {
        lastMessageText = context.l10n.tapToStartChatting;
        lastMessageTime = '';
      }

      final unreadRes = await client
          .from('messages')
          .select('id')
          .eq('thread_user_id', myId)
          .eq('sender_role', 'staff')
          .eq('is_read', false)
          .eq('hidden_for_member', false)
          .eq('deleted_for_everyone', false);

      unreadCount = (unreadRes is List) ? unreadRes.length : 0;

      if (mounted) {
        setState(() => isLoading = false);
      }

      if (!hasOpenedInitial && (widget.initialOrderId != null || widget.initialPreselectText != null)) {
        hasOpenedInitial = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openSupportChat(preselectText: widget.initialPreselectText, orderId: widget.initialOrderId);
        });
      }
    } catch (_) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  String _formatTime(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      final now = DateTime.now();
      if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
        final locale = Localizations.localeOf(context).toString();
        return DateFormat.jm(locale).format(dt);
      }
      final locale = Localizations.localeOf(context).toString();
      return DateFormat.yMd(locale).format(dt);
    } catch (_) {
      return '';
    }
  }

  bool _isSupportOnline() {
    final nowUtc = DateTime.now().toUtc();
    final myTime = nowUtc.add(const Duration(hours: 8)); // Malaysia UTC+8
    final hour = myTime.hour;
    return hour >= 9 && hour < 18;
  }

  Future<void> _openSupportChat({String? preselectText, int? orderId}) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (!auth.isLoggedIn) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          preselectText: preselectText,
          initialOrderId: orderId,
        ),
      ),
    );
    _loadSupportThreadStatus();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final isOnline = _isSupportOnline();

    if (!auth.isLoggedIn) {
      return Scaffold(
        backgroundColor: AppTheme.bg(context),
        body: Container(
          decoration: AppTheme.backgroundDecoration(context),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 70, color: AppTheme.borderColor(context)),
                  SizedBox(height: 16),
                  Text(context.l10n.signInRequired, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                  SizedBox(height: 8),
                  Text(context.l10n.pleaseSignInToContinue, textAlign: TextAlign.center, style: TextStyle(color: AppTheme.subtext(context))),
                  SizedBox(height: 24),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.borderColor(context), foregroundColor: AppTheme.onAccent(context)),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                    child: Text(context.l10n.loginRegister),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      body: Container(
        decoration: AppTheme.backgroundDecoration(context),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header & New Enquiry (+) Button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.l10n.messages, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                    IconButton(
                      icon: Icon(Icons.add_circle_outline_rounded, color: AppTheme.borderColor(context), size: 26),
                      tooltip: context.l10n.newEnquiry,
                      onPressed: () => _openSupportChat(preselectText: context.l10n.supportMessagePrefix),
                    ),
                  ],
                ),
              ),

              // Status Bar (Online / Offline)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.card(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOnline ? Colors.green : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isOnline ? context.l10n.supportOnline : context.l10n.supportOffline,
                        style: TextStyle(color: AppTheme.subtext(context), fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Quick Topic Chips Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <MapEntry<String, String>>[
                      MapEntry(context.l10n.orderIssue, context.l10n.orderIssue),
                      MapEntry(context.l10n.productQuestion, context.l10n.productQuestion),
                      MapEntry(context.l10n.deliveryTopic, context.l10n.deliveryTopic),
                      MapEntry(context.l10n.refundTopic, context.l10n.refundTopic),
                      MapEntry(context.l10n.otherTopic, context.l10n.otherTopic),
                    ].map((topic) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          backgroundColor: AppTheme.card(context),
                          labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold),
                          side: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.4)),
                          label: Text(topic.key),
                          onPressed: () {
                            _openSupportChat(preselectText: '${context.l10n.supportMessagePrefix}${topic.value}');
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Conversations Inbox List (Single Permanent Support Thread)
              Expanded(
                child: isLoading
                    ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          GestureDetector(
                            onTap: () => _openSupportChat(),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.card(context),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: unreadCount > 0 ? AppTheme.borderColor(context) : AppTheme.borderColor(context)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.15),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Stack(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: AppTheme.borderColor(context).withOpacity(0.18),
                                          shape: BoxShape.circle,
                                          border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                                        ),
                                        child: Icon(Icons.support_agent_rounded, color: AppTheme.borderColor(context), size: 24),
                                      ),
                                      if (unreadCount > 0)
                                        Positioned(
                                          right: 0,
                                          top: 0,
                                          child: Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                                            child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              context.l10n.urbanNestSupport,
                                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.text(context)),
                                            ),
                                            Text(
                                              lastMessageTime,
                                              style: TextStyle(color: AppTheme.subtext(context), fontSize: 11),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          context.l10n.officialSupport,
                                          style: TextStyle(color: AppTheme.borderColor(context), fontSize: 11, fontWeight: FontWeight.w600),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          lastMessageText,
                                          style: TextStyle(color: unreadCount > 0 ? AppTheme.text(context) : AppTheme.subtext(context), fontSize: 13, fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),

              // Footer info
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  context.l10n.supportHours,
                  style: TextStyle(color: AppTheme.subtext(context), fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Chat Detail Screen for Support Thread
class ChatDetailScreen extends StatefulWidget {
  final String? preselectText;
  final int? initialOrderId;

  const ChatDetailScreen({
    super.key,
    this.preselectText,
    this.initialOrderId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  List messages = [];
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  bool loading = true;
  bool _isRefreshing = false;
  bool _progressDialogOpen = false;
  RealtimeChannel? _realtimeSub;

  @override
  void initState() {
    super.initState();
    if (widget.preselectText != null) {
      _msgCtrl.text = widget.preselectText!;
    }
    _loadMessagesAndMarkRead();
    _subscribeRealtime();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    if (_realtimeSub != null) {
      Supabase.instance.client.removeChannel(_realtimeSub!);
    }
    super.dispose();
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _refreshChat() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await _loadMessagesAndMarkRead();
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  void _showProgressDialog(String message) {
    if (!mounted || _progressDialogOpen) return;
    _progressDialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          backgroundColor: colors.surface,
          content: SizedBox(
            width: 220,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(color: colors.primary, backgroundColor: colors.primary.withOpacity(0.18)),
                const SizedBox(height: 18),
                Text(message, textAlign: TextAlign.center, style: TextStyle(color: colors.onSurface, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );
      }
    );
  }

  void _hideProgressDialog() {
    if (!_progressDialogOpen || !mounted) return;
    _progressDialogOpen = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _showMessageDeleteOptions(Map m) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final int msgId = (m['id'] as num).toInt();
    final int senderId = (m['sender_id'] as num?)?.toInt() ?? 0;
    final bool isMyMessage = senderId == auth.userId;

    final colors = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final sheetColors = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(color: sheetColors.onSurface.withOpacity(0.35), borderRadius: BorderRadius.circular(2)),
                ),
                ListTile(
                  leading: Icon(Icons.delete_outline, color: sheetColors.primary),
                  title: Text(context.l10n.deleteForMe, style: TextStyle(color: sheetColors.onSurface, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmAndDeleteMessage(msgId, 'me');
                  },
                ),
                if (isMyMessage)
                  ListTile(
                    leading: Icon(Icons.delete_forever, color: sheetColors.error),
                    title: Text(context.l10n.deleteForEveryone, style: TextStyle(color: sheetColors.error, fontWeight: FontWeight.bold)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmAndDeleteMessage(msgId, 'everyone');
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmAndDeleteMessage(int msgId, String mode) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.card(context),
        title: Text(context.l10n.deleteMessage, style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold)),
        content: Text(
          context.l10n.deleteMessageConfirm,
          style: TextStyle(color: AppTheme.subtext(context)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _showProgressDialog(localizedUiText(context, 'Deleting message…', '正在删除消息…', 'Memadam mesej…'));
      try {
        final auth = Provider.of<AuthService>(context, listen: false);
        final api = Provider.of<ApiService>(context, listen: false);
        final res = await api.deleteMessage(messageId: msgId, userId: auth.userId, mode: mode);
        if (res['success'] == true) {
          await _loadMessagesAndMarkRead();
          if (mounted) {
            await Provider.of<BadgeProvider>(context, listen: false).refreshBadges();
          }
        } else if (mounted) {
          TopToast.show(context, res['message'] ?? context.l10n.deleteMessageFailed, type: ToastType.error);
        }
      } catch (_) {
        if (mounted) TopToast.show(context, context.l10n.deleteMessageFailed, type: ToastType.error);
      } finally {
        _hideProgressDialog();
      }
    }
  }

  Future<void> _loadMessagesAndMarkRead() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    final myId = auth.userId;

    try {
      final msgs = await api.getMessagesForThread(myId);
      // A read-receipt failure must not discard the conversation we just loaded.
      try {
        await Supabase.instance.client
            .from('messages')
            .update({'is_read': true})
            .eq('thread_user_id', myId)
            .eq('sender_role', 'staff')
            .eq('is_read', false);
      } catch (error) {
        debugPrint('Could not mark support messages as read: $error');
      }
      await Provider.of<BadgeProvider>(context, listen: false).refreshBadges();

      if (mounted) {
        setState(() {
          messages = msgs;
          loading = false;
        });
        _scrollToLatest();
      }

      if (widget.initialOrderId != null) {
        // Send initial order attachment message if not already sent
        bool hasOrderAttached = messages.any((m) => m['order_id'] == widget.initialOrderId);
        if (!hasOrderAttached) {
          await _sendCustomMessage('Hi, I need assistance regarding this order.', orderId: widget.initialOrderId);
        }
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  void _subscribeRealtime() {
    final auth = Provider.of<AuthService>(context, listen: false);
    final myId = auth.userId;

    _realtimeSub = Supabase.instance.client
        .channel('public:messages:thread_$myId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'thread_user_id',
            value: myId,
          ),
          callback: (payload) {
            _loadMessagesAndMarkRead();
          },
        )
        .subscribe();
  }

  Future<void> _sendCustomMessage(String text, {int? orderId, String? imageUrl}) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    final myId = auth.userId;

    final result = await api.sendMessageForThread(
      senderId: myId,
      threadUserId: myId,
      message: text,
      senderRole: 'member',
      orderId: orderId,
      imageUrl: imageUrl,
    );
    if (result['success'] != true) {
      if (mounted) {
        TopToast.show(
          context,
          result['message']?.toString() ?? 'Message could not be sent. Please try again.',
          type: ToastType.error,
        );
      }
      return;
    }
    _msgCtrl.clear();
    await _loadMessagesAndMarkRead();
  }

  Future<void> _sendText() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    await _sendCustomMessage(text);
  }

  void _showAttachmentOptions() {
    final colors = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final sheetColors = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(color: sheetColors.onSurface.withOpacity(0.35), borderRadius: BorderRadius.circular(2)),
                ),
                ListTile(
                  leading: Icon(Icons.collections_rounded, color: sheetColors.primary),
                  title: Text(context.l10n.photoFromGallery, style: TextStyle(color: sheetColors.onSurface, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndUploadImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.camera_alt_rounded, color: sheetColors.primary),
                  title: Text(context.l10n.takePhoto, style: TextStyle(color: sheetColors.onSurface, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndUploadImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.attach_file_rounded, color: sheetColors.primary),
                  title: Text(localizedUiText(context, 'Upload document', '上传文件', 'Muat naik dokumen'), style: TextStyle(color: sheetColors.onSurface, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndUploadDocument();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _confirmAttachment({required String label, required Widget preview}) async {
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => AttachmentPreviewScreen(label: label, preview: preview),
          ),
        ) ??
        false;
  }

  Future<void> _pickAndUploadImage(ImageSource source) async {
    final picker = ImagePicker();
    final photo = await picker.pickImage(
      source: source,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (photo == null) return;
    if (!await _confirmAttachment(
      label: localizedUiText(context, 'Send photo?', '发送照片？', 'Hantar foto?'),
      preview: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(photo.path), height: 280, width: double.infinity, fit: BoxFit.contain),
      ),
    )) return;

    final authUid = Supabase.instance.client.auth.currentUser?.id;
    if (authUid == null) return;
    final fileName = '$authUid/chat_${DateTime.now().millisecondsSinceEpoch}.jpg';
    _showProgressDialog(localizedUiText(context, 'Sending photo…', '正在发送照片…', 'Menghantar foto…'));

    try {
      await Supabase.instance.client.storage.from('chat-attachments').uploadBinary(
        fileName,
        await photo.readAsBytes(),
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
      await _sendCustomMessage('', imageUrl: fileName);
    } on StorageException catch (e) {
      final message = e.message.toLowerCase().contains('bucket not found')
          ? localizedUiText(context, 'Attachment storage is not set up in Supabase yet. Ask the project admin to run the chat attachment SQL migration.', 'Supabase 尚未设置附件存储。请项目管理员运行聊天附件 SQL 迁移。', 'Storan lampiran belum disediakan dalam Supabase. Minta pentadbir projek menjalankan migrasi SQL lampiran chat.')
          : localizedUiText(context, 'Could not upload the photo. Check your connection and try again.', '照片上传失败，请检查网络后重试。', 'Foto tidak dapat dimuat naik. Periksa sambungan internet dan cuba lagi.');
      if (mounted) TopToast.show(context, message, type: ToastType.error);
    } catch (_) {
      if (mounted) TopToast.show(context, localizedUiText(context, 'Could not upload the photo. Check your connection and try again.', '照片上传失败，请检查网络后重试。', 'Foto tidak dapat dimuat naik. Periksa sambungan internet dan cuba lagi.'), type: ToastType.error);
    } finally {
      _hideProgressDialog();
    }
  }

  Future<void> _pickAndUploadDocument() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'xls', 'xlsx', 'csv'],
    );
    if (picked.isEmpty) return;

    final attachment = picked.single;
    if (!await _confirmAttachment(
      label: localizedUiText(context, 'Send document?', '发送文件？', 'Hantar dokumen?'),
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.description_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(attachment.name, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        ],
      ),
    )) return;

    final authUid = Supabase.instance.client.auth.currentUser?.id;
    if (authUid == null) {
      if (mounted) TopToast.show(context, localizedUiText(context, 'Could not read the selected document.', '无法读取所选文件。', 'Dokumen yang dipilih tidak dapat dibaca.'), type: ToastType.error);
      return;
    }
    _showProgressDialog(localizedUiText(context, 'Sending document…', '正在发送文件…', 'Menghantar dokumen…'));

    try {
      final bytes = await attachment.readAsBytes();
      final extension = (attachment.extension ?? '').toLowerCase();
      final contentType = switch (extension) {
        'pdf' => 'application/pdf',
        'doc' => 'application/msword',
        'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'xls' => 'application/vnd.ms-excel',
        'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'csv' => 'text/csv',
        _ => 'text/plain',
      };
      final safeName = attachment.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final path = '$authUid/chat_${DateTime.now().millisecondsSinceEpoch}_$safeName';
      await Supabase.instance.client.storage.from('chat-attachments').uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: contentType),
      );
      await _sendCustomMessage('FILE:${attachment.name}', imageUrl: path);
    } on StorageException catch (e) {
      final message = e.message.toLowerCase().contains('bucket not found')
          ? localizedUiText(context, 'Attachment storage is not set up in Supabase yet. Ask the project admin to run the chat attachment SQL migration.', 'Supabase 尚未设置附件存储。请项目管理员运行聊天附件 SQL 迁移。', 'Storan lampiran belum disediakan dalam Supabase. Minta pentadbir projek menjalankan migrasi SQL lampiran chat.')
          : localizedUiText(context, 'Could not upload the document. Check your connection and try again.', '文件上传失败，请检查网络后重试。', 'Dokumen tidak dapat dimuat naik. Periksa sambungan internet dan cuba lagi.');
      if (mounted) TopToast.show(context, message, type: ToastType.error);
    } catch (_) {
      if (mounted) TopToast.show(context, localizedUiText(context, 'Could not upload the document. Check your connection and try again.', '文件上传失败，请检查网络后重试。', 'Dokumen tidak dapat dimuat naik. Periksa sambungan internet dan cuba lagi.'), type: ToastType.error);
    } finally {
      _hideProgressDialog();
    }
  }

  Future<void> _openRemoteAttachment(String url, String fileName) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Download failed');
      }
      final tempDir = await getTemporaryDirectory();
      final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final file = File('${tempDir.path}/$safeName');
      await file.writeAsBytes(response.bodyBytes, flush: true);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        TopToast.show(context, 'No app is available to open this document.', type: ToastType.warning);
      }
    } catch (e) {
      if (mounted) TopToast.show(context, 'Could not open the attachment.', type: ToastType.error);
    }
  }

  String _formatMsgTime(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      return DateFormat.jm(Localizations.localeOf(context).toString()).format(dt);
    } catch (_) {
      return '';
    }
  }

  String _formatDateHeader(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      final now = DateTime.now();
      if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
        return context.l10n.today;
      }
      final yesterday = now.subtract(const Duration(days: 1));
      if (dt.day == yesterday.day && dt.month == yesterday.month && dt.year == yesterday.year) {
        return context.l10n.yesterday;
      }
      return DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(dt);
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.card(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: AppTheme.borderColor(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.borderColor(context),
              child: Icon(Icons.support_agent_rounded, size: 18, color: Colors.black),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.urbanNestSupport, style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 16)),
                Text(context.l10n.officialSupport, style: TextStyle(color: AppTheme.borderColor(context), fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: localizedUiText(context, 'Refresh messages', '刷新消息', 'Muat semula mesej'),
            onPressed: _isRefreshing ? null : _refreshChat,
            icon: _isRefreshing
                ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.borderColor(context)))
                : Icon(Icons.refresh_rounded, color: AppTheme.borderColor(context)),
          ),
        ],
      ),
      body: Container(
        decoration: AppTheme.backgroundDecoration(context),
        child: Column(
          children: [
            Expanded(
              child: loading
                  ? Center(child: CircularProgressIndicator(color: AppTheme.borderColor(context)))
                  : messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.support_agent_rounded, size: 60, color: AppTheme.borderColor(context)),
                                SizedBox(height: 12),
                                Text(context.l10n.chatWithSupport, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.text(context))),
                                SizedBox(height: 6),
                                Text(context.l10n.howCanWeHelp, style: TextStyle(color: AppTheme.subtext(context))),
                                const SizedBox(height: 20),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [context.l10n.whereIsMyOrder, context.l10n.returnItemRequest, context.l10n.productQuestion].map((chip) {
                                    return ActionChip(
                                      backgroundColor: AppTheme.card(context),
                                      labelStyle: TextStyle(color: AppTheme.borderColor(context), fontSize: 12, fontWeight: FontWeight.bold),
                                      side: BorderSide(color: AppTheme.borderColor(context).withOpacity(0.4)),
                                      label: Text(chip),
                                      onPressed: () => _sendCustomMessage(chip),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(16),
                          itemCount: messages.length,
                          itemBuilder: (_, i) {
                            final m = messages[i];
                            final senderRole = m['sender_role']?.toString().toLowerCase() ?? 'member';
                            final isMe = senderRole == 'member';
                            final imageUrl = m['_attachment_url']?.toString() ?? m['image_url']?.toString();
                            final messageText = m['message']?.toString() ?? '';
                            final isDocument = messageText.startsWith('FILE:');
                            final attachmentName = isDocument ? messageText.substring(5) : '';
                            final orderData = m['orders'];
                            final bool hasOrderData = orderData is Map;
                            final bool hasImage = imageUrl != null && imageUrl.isNotEmpty && !isDocument;
                            final bool hasMsgText = messageText.isNotEmpty && !isDocument;
                            final isRead = m['is_read'] == true;

                            String? dateHeader;
                            if (i == 0) {
                              dateHeader = _formatDateHeader(m['created_at']);
                            } else {
                              final prevDate = _formatDateHeader(messages[i - 1]['created_at']);
                              final currDate = _formatDateHeader(m['created_at']);
                              if (prevDate != currDate) {
                                dateHeader = currDate;
                              }
                            }

                            final bool deletedForEveryone = m['deleted_for_everyone'] == true;

                            return Column(
                              children: [
                                if (dateHeader != null && dateHeader.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.card(context),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: AppTheme.borderColor(context)),
                                        ),
                                        child: Text(dateHeader, style: TextStyle(color: AppTheme.subtext(context), fontSize: 11, fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                  ),
                                Align(
                                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                  child: GestureDetector(
                                    onLongPress: deletedForEveryone ? null : () => _showMessageDeleteOptions(m),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        if (!isMe) ...[
                                          const CircleAvatar(
                                            radius: 12,
                                            backgroundColor: Colors.grey,
                                            child: Icon(Icons.support_agent_rounded, size: 14, color: Colors.white),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        Flexible(
                                          child: Container(
                                            margin: const EdgeInsets.only(bottom: 12),
                                            padding: const EdgeInsets.all(12),
                                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                                            decoration: BoxDecoration(
                                              color: deletedForEveryone
                                                  ? Colors.grey.withOpacity(0.15)
                                                  : (isMe ? AppTheme.borderColor(context).withOpacity(0.25) : AppTheme.card(context)),
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(
                                                color: deletedForEveryone
                                                    ? Colors.grey.withOpacity(0.3)
                                                    : (isMe ? AppTheme.borderColor(context).withOpacity(0.5) : AppTheme.borderColor(context)),
                                              ),
                                            ),
                                            child: deletedForEveryone
                                                ? Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      const Icon(Icons.block, size: 14, color: Colors.grey),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        'This message was deleted',
                                                        style: TextStyle(
                                                          color: AppTheme.subtext(context),
                                                          fontStyle: FontStyle.italic,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        _formatMsgTime(m['created_at']),
                                                        style: TextStyle(fontSize: 10, color: AppTheme.subtext(context)),
                                                      ),
                                                    ],
                                                  )
                                                : Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      if (hasOrderData) ...[
                                                        Container(
                                                          margin: const EdgeInsets.only(bottom: 8),
                                                          padding: const EdgeInsets.all(10),
                                                          decoration: BoxDecoration(
                                                            color: Colors.black26,
                                                            borderRadius: BorderRadius.circular(10),
                                                            border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                                                          ),
                                                          child: Column(
                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                            children: [
                                                              Text(context.l10n.orderID + ' #${(orderData as Map)['order_number'] ?? (orderData as Map)['id']}', style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 13)),
                                                              SizedBox(height: 2),
                                                              Text(context.l10n.orderTotalStatus(
                                                                ((orderData as Map)['total_amount'] as num?)?.toStringAsFixed(2) ?? '0.00',
                                                                getLocalizedOrderStatus((orderData as Map)['status']?.toString() ?? 'pending', context),
                                                              ), style: TextStyle(color: AppTheme.subtext(context), fontSize: 11)),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                      if (isDocument && imageUrl != null && imageUrl.isNotEmpty) ...[
                                                        InkWell(
                                                          onTap: () => _openRemoteAttachment(imageUrl, attachmentName),
                                                          child: Container(
                                                            padding: const EdgeInsets.all(12),
                                                            decoration: BoxDecoration(
                                                              color: AppTheme.bg(context).withOpacity(0.5),
                                                              borderRadius: BorderRadius.circular(10),
                                                            ),
                                                            child: Row(
                                                              mainAxisSize: MainAxisSize.min,
                                                              children: [
                                                                Icon(Icons.description_outlined, color: AppTheme.borderColor(context)),
                                                                const SizedBox(width: 8),
                                                                Flexible(child: Text(attachmentName, style: TextStyle(color: AppTheme.text(context)), maxLines: 2, overflow: TextOverflow.ellipsis)),
                                                                const SizedBox(width: 6),
                                                                Icon(Icons.download_rounded, size: 18, color: AppTheme.borderColor(context)),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(height: 6),
                                                      ],
                                                      if (hasImage) ...[
                                                        ClipRRect(
                                                          borderRadius: BorderRadius.circular(10),
                                                          child: Image.network(
                                                            imageUrl!,
                                                            height: 180,
                                                            width: double.infinity,
                                                            fit: BoxFit.cover,
                                                            errorBuilder: (_, __, ___) => Text(context.l10n.imageLoadFailed, style: TextStyle(color: Colors.red)),
                                                          ),
                                                        ),
                                                        const SizedBox(height: 6),
                                                      ],
                                                      if (hasMsgText) ...[
                                                        Text(
                                                          m['message'].toString(),
                                                          style: TextStyle(color: AppTheme.text(context), fontSize: 14, height: 1.4),
                                                        ),
                                                      ],
                                                      const SizedBox(height: 4),
                                                      Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Text(_formatMsgTime(m['created_at']), style: TextStyle(fontSize: 10, color: AppTheme.subtext(context))),
                                                          if (isMe) ...[
                                                            const SizedBox(width: 4),
                                                            Icon(
                                                              isRead ? Icons.done_all : Icons.done,
                                                              size: 12,
                                                              color: isRead ? AppTheme.borderColor(context) : AppTheme.subtext(context),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (isMe && i == messages.length - 1 && isRead)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8, right: 4),
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Text(context.l10n.seen, style: TextStyle(fontSize: 10, color: AppTheme.borderColor(context), fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
            ),

            // Input Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.card(context),
                border: Border(top: BorderSide(color: AppTheme.borderColor(context))),
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.add_rounded, color: AppTheme.borderColor(context), size: 26),
                      tooltip: context.l10n.sendPhoto,
                      onPressed: _showAttachmentOptions,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        maxLength: 1000,
                        style: TextStyle(color: AppTheme.text(context)),
                        decoration: InputDecoration(
                          hintText: context.l10n.typeAMessage,
                          hintStyle: TextStyle(color: AppTheme.subtext(context)),
                          border: InputBorder.none,
                          counterText: '',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        ),
                        onSubmitted: (_) => _sendText(),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.send_rounded, color: AppTheme.borderColor(context)),
                      onPressed: _sendText,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AttachmentPreviewScreen extends StatelessWidget {
  final String label;
  final Widget preview;

  const AttachmentPreviewScreen({required this.label, required this.preview});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: colors.surface,
        title: Text(label, style: TextStyle(color: colors.onSurface)),
        iconTheme: IconThemeData(color: colors.onSurface),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
                    child: preview,
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(context.l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filled(
                    tooltip: localizedUiText(context, 'Send', '发送', 'Hantar'),
                    onPressed: () => Navigator.pop(context, true),
                    style: IconButton.styleFrom(backgroundColor: colors.primary, foregroundColor: colors.onPrimary),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}