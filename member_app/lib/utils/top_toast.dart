import 'package:flutter/material.dart';
import 'app_toast.dart';
export 'app_toast.dart';

class TopToast {
  static void show(
    BuildContext context,
    String message, {
    ToastType type = ToastType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    AppToast.show(
      context,
      message,
      type: type,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }
}
