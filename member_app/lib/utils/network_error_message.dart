import 'package:flutter/widgets.dart';

class NetworkErrorMessage {
  static const _english =
      'No internet connection. Check your Wi-Fi or mobile data and try again.';
  static const _malay =
      'Tiada sambungan internet. Semak Wi-Fi atau data mudah alih dan cuba lagi.';
  static const _chinese = '没有网络连接。请检查 Wi-Fi 或移动数据后重试。';

  static bool isNetworkFailure(Object? error) {
    final text = error?.toString().toLowerCase() ?? '';
    return text.contains('socketexception') ||
        text.contains('clientexception') ||
        text.contains('handshakeexception') ||
        text.contains('failed host lookup') ||
        text.contains('no address associated with hostname') ||
        text.contains('network is unreachable') ||
        text.contains('connection refused') ||
        text.contains('connection reset') ||
        text.contains('connection closed') ||
        text.contains('unable to connect') ||
        text.contains('no internet connection') ||
        text.contains('check your internet connection');
  }

  static String localized(BuildContext context) {
    switch (Localizations.localeOf(context).languageCode.toLowerCase()) {
      case 'ms':
        return _malay;
      case 'zh':
        return _chinese;
      default:
        return _english;
    }
  }

  static String sanitize(BuildContext context, Object? message) {
    return isNetworkFailure(message) ? localized(context) : message.toString();
  }

  static String sanitizeEnglish(Object? message) {
    return isNetworkFailure(message) ? _english : message.toString();
  }
}
