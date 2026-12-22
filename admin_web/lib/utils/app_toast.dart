import 'dart:async';
import 'package:flutter/material.dart';

enum ToastType { success, error, info, warning }

class AppToast {
  static OverlayEntry? _entry;

  static void dismiss() {
    _entry?.remove();
    _entry = null;
  }

  static void show(
    BuildContext context,
    String message, {
    ToastType type = ToastType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    dismiss(); // only one toast at a time
    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastView(
        message: message,
        type: type,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
        onDone: () {
          if (_entry == entry) {
            entry.remove();
            _entry = null;
          }
        },
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }
}

class _ToastView extends StatefulWidget {
  final String message;
  final ToastType type;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDone;

  const _ToastView({
    required this.message,
    required this.type,
    required this.duration,
    required this.onDone,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 250));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _timer = Timer(widget.duration, _close);
  }

  Future<void> _close() async {
    _timer?.cancel();
    if (!mounted) return;
    await _c.reverse();
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    switch (widget.type) {
      case ToastType.success:
        color = const Color(0xFF4CAF50);
        icon = Icons.check_circle;
        break;
      case ToastType.error:
        color = const Color(0xFFE53935);
        icon = Icons.error;
        break;
      case ToastType.info:
        color = const Color(0xFFD4AF37);
        icon = Icons.info;
        break;
      case ToastType.warning:
        color = const Color(0xFFFFB74D);
        icon = Icons.warning_amber_rounded;
        break;
    }

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, -1.5), end: Offset.zero)
              .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic)),
          child: FadeTransition(
            opacity: _c,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Dismissible(
                    key: UniqueKey(),
                    direction: DismissDirection.up, // swipe up to close
                    onDismissed: (_) => widget.onDone(),
                    child: Material(
                      color: const Color(0xFF1C1C1C), // fully opaque, not blurry
                      elevation: 8,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: color.withOpacity(0.8)),
                        ),
                        child: Row(
                          children: [
                            Icon(icon, color: color, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                              ),
                            ),
                            if (widget.actionLabel != null)
                              TextButton(
                                onPressed: () {
                                  _close();
                                  widget.onAction?.call();
                                },
                                child: Text(widget.actionLabel!,
                                    style: const TextStyle(color: Color(0xFFD4AF37))),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
