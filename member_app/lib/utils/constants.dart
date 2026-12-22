import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../services/theme_service.dart';
import '../screens/home_screen.dart';
import '../screens/admin_mobile_screen.dart';
import 'app_toast.dart';

final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

void goHome(BuildContext context, String? role, [String? email]) {
  final rawEmail = (email ?? '').trim().toLowerCase();
  final rawRole = (role ?? '').trim().toLowerCase();
  final normalizedRole = rawRole.replaceAll(RegExp(r'[\s-]+'), '_');

  final isAdminShell = rawEmail == 'admin@urbannest.com' ||
      ['admin', 'owner', 'manager', 'support_lead', 'staff'].contains(normalizedRole);

  final destination = isAdminShell ? 'AdminMobileScreen' : 'HomeScreen';
  debugPrint('Auth login: email=$rawEmail, roleFound=$normalizedRole, destination=$destination');

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => isAdminShell ? const AdminMobileScreen() : const HomeScreen()),
    (route) => false,
  );
}

DateTime? _lastBackTime;
Future<bool> handleBackPress(BuildContext context) async {
  final now = DateTime.now();
  if (_lastBackTime == null || now.difference(_lastBackTime!) > const Duration(seconds: 2)) {
    _lastBackTime = now;
    AppToast.show(
      context,
      'Press back again to exit',
      type: ToastType.info,
      duration: const Duration(seconds: 2),
    );
    return false;
  }
  SystemNavigator.pop();
  return true;
}

class AppColors {
  static const Color darkBg = Color(0xFF0F0F0F);
  static const Color cardBg = Color(0xFF1A1A1A);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFE8C872);
  static const Color goldDark = Color(0xFFB8860B);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
}

String paymentLabel(String? method) {
  if (method == null || method.isEmpty) return 'N/A';
  final m = method.toLowerCase();
  if (m.contains('free') || m.contains('gift')) return 'Free Gift';
  if (m.contains('card') || m.contains('credit') || m.contains('stripe')) return 'Credit / Debit Card';
  if (m.contains('fpx') || m.contains('bank')) return 'FPX Online Banking';
  if (m.contains('tng') || m.contains('touch')) return 'Touch \'n Go eWallet';
  if (m.contains('paypal')) return 'PayPal';
  if (m.contains('wallet')) return 'UrbanNest Wallet';
  if (m.contains('cod') || m.contains('cash')) return 'Cash on Delivery';
  return method;
}

class AppTheme {
  static Color bg(BuildContext context) {
    try {
      final theme = Provider.of<ThemeProvider>(context);
      return theme.palette.background;
    } catch (_) {
      return Color(0xFF0F0F0F);
    }
  }

  static BoxDecoration backgroundDecoration(BuildContext context) {
    try {
      final theme = Provider.of<ThemeProvider>(context);
      return BoxDecoration(color: theme.palette.background);
    } catch (_) {
      return BoxDecoration(color: Color(0xFF0F0F0F));
    }
  }

  static Color card(BuildContext context) {
    try {
      final theme = Provider.of<ThemeProvider>(context);
      return theme.palette.surface;
    } catch (_) {
      return Color(0xFF1A1A1A);
    }
  }

  static Color text(BuildContext context) {
    try {
      final theme = Provider.of<ThemeProvider>(context);
      return theme.palette.textPrimary;
    } catch (_) {
      return Colors.white;
    }
  }

  static Color subtext(BuildContext context) {
    try {
      final theme = Provider.of<ThemeProvider>(context);
      return theme.palette.textMuted;
    } catch (_) {
      return Colors.grey;
    }
  }

  static Color borderColor(BuildContext context) {
    try {
      final theme = Provider.of<ThemeProvider>(context);
      return theme.palette.accent;
    } catch (_) {
      return Color(0xFFD4AF37);
    }
  }

  static Color accent(BuildContext context) {
    try {
      final theme = Provider.of<ThemeProvider>(context);
      return theme.palette.accent;
    } catch (_) {
      return const Color(0xFFD4AF37);
    }
  }

  static Color onAccent(BuildContext context) {
    try {
      return Provider.of<ThemeProvider>(context).palette.onAccent;
    } catch (_) {
      return Colors.black;
    }
  }

  static Color border(BuildContext context) => borderColor(context);
}



/// Parses backend timestamps as UTC when the value has no explicit offset,
/// then converts them to the device's local time for consistent order displays.
DateTime? parseBackendDateTime(String? value) {
  final raw = value?.trim();
  if (raw == null || raw.isEmpty) return null;
  final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false).hasMatch(raw);
  return DateTime.tryParse(hasZone ? raw : '${raw}Z')?.toLocal();
}

class SupabaseConfig {
  static const String url = 'https://gztewisqnokfmmgcopqq.supabase.co';
  static const String anonKey = 'sb_publishable_b1rEN-kckXh9ESQpV9hgVw_SKZoJML3';
}

/// Utility function to resolve and sanitize 3D / AR model paths and URLs.
String resolveModelUrl(String? rawModel, {String? productName}) {
  const String defaultChairGlb =
      'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/SheenChair/glTF-Binary/SheenChair.glb';
  const String localSofaGlb = 'assets/models/sofa.glb';
  const String localChairGlb = 'assets/models/chair.glb';

  // Helper to get fallback model based on product name or hint string
  String getFallbackAsset([String? hintText]) {
    final combined = '${productName ?? ''} ${hintText ?? ''}'.toLowerCase();
    if (combined.contains('sofa') ||
        combined.contains('couch') ||
        combined.contains('sectional') ||
        combined.contains('luxe')) {
      return localSofaGlb;
    }
    if (combined.contains('chair') ||
        combined.contains('armchair') ||
        combined.contains('seat') ||
        combined.contains('dining') ||
        combined.contains('stool')) {
      return localChairGlb;
    }
    return defaultChairGlb;
  }

  if (rawModel == null) {
    return getFallbackAsset();
  }

  // Sanitize input: remove accidental internal spaces, line breaks, and quotes
  String clean = rawModel
      .trim()
      .replaceAll('\n', '')
      .replaceAll('\r', '')
      .replaceAll('\t', '')
      .replaceAll(' ', '')
      .replaceAll('"', '')
      .replaceAll("'", '');

  if (clean.isEmpty || clean == 'none' || clean.length < 3) {
    return getFallbackAsset();
  }

  // Network URLs (Supabase, GitHub, CDN, Google Drive, Dropbox, etc.)
  if (clean.startsWith('http://') || clean.startsWith('https://')) {
    // 1. Convert GitHub web page link (blob) to raw binary link
    // e.g. https://github.com/user/repo/blob/main/model.glb -> https://raw.githubusercontent.com/user/repo/main/model.glb
    if (clean.contains('github.com/') && clean.contains('/blob/')) {
      clean = clean.replaceAll('github.com/', 'raw.githubusercontent.com/').replaceAll('/blob/', '/');
    }
    // 2. Convert Google Drive share link to direct download link
    // e.g. https://drive.google.com/file/d/FILE_ID/view... -> https://drive.google.com/uc?export=download&id=FILE_ID
    if (clean.contains('drive.google.com/file/d/')) {
      final reg = RegExp(r'drive\.google\.com/file/d/([^/]+)');
      final match = reg.firstMatch(clean);
      if (match != null && match.groupCount >= 1) {
        clean = 'https://drive.google.com/uc?export=download&id=${match.group(1)}';
      }
    }
    // 3. Convert Dropbox link to raw direct download link
    if (clean.contains('dropbox.com/') && (clean.endsWith('?dl=0') || !clean.contains('raw=1'))) {
      clean = clean.replaceAll('?dl=0', '?raw=1');
      if (!clean.contains('raw=1')) {
        clean = clean.contains('?') ? '$clean&raw=1' : '$clean?raw=1';
      }
    }

    try {
      final uri = Uri.parse(clean);
      if (uri.hasAuthority && uri.host.isNotEmpty) {
        return uri.toString();
      }
    } catch (_) {}
    return getFallbackAsset(clean);
  }

  // Known local assets
  if (clean == localSofaGlb || clean == localChairGlb) {
    return clean;
  }

  // Match keyword in model string path
  final lowerClean = clean.toLowerCase();
  if (lowerClean.contains('sofa') || lowerClean.contains('couch') || lowerClean.contains('sectional')) {
    return localSofaGlb;
  }
  if (lowerClean.contains('chair') || lowerClean.contains('armchair') || lowerClean.contains('seat')) {
    return localChairGlb;
  }

  if (clean.startsWith('assets/models/')) {
    return getFallbackAsset(clean);
  }

  if (clean.startsWith('assets/')) {
    return clean;
  }

  if (clean.startsWith('models/')) {
    final assetPath = 'assets/$clean';
    if (assetPath == localSofaGlb || assetPath == localChairGlb) {
      return assetPath;
    }
    return getFallbackAsset(clean);
  }

  return getFallbackAsset(clean);
}

/// Helper to display product images safely from network URLs or local uploaded files.
Widget buildProductImage(String? url, {BuildContext? context, double? width, double? height, BoxFit fit = BoxFit.cover, Widget? placeholder}) {
  final bgColor = context != null ? AppTheme.card(context) : Color(0xFF1A1A1A);
  final borderColor = context != null ? AppTheme.borderColor(context) : Color(0xFFD4AF37);
  final fallback = placeholder ?? Container(
    width: width ?? 75,
    height: height ?? 75,
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: borderColor.withValues(alpha: 0.4)),
    ),
    child: Center(child: Icon(Icons.add_a_photo_rounded, color: borderColor, size: 28)),
  );
  if (url == null || url.trim().isEmpty) return fallback;
  final trimmed = url.trim();

  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return Image.network(
      trimmed,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  try {
    final file = File(trimmed);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
  } catch (_) {}

  return Image.network(
    trimmed,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (_, __, ___) => fallback,
  );
}

String? extractYouTubeId(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return null;
  if (RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(trimmed)) {
    return trimmed;
  }
  final regExp = RegExp(
    r'^(?:https?:\/\/)?(?:www\.)?(?:youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
    caseSensitive: false,
  );
  final match = regExp.firstMatch(trimmed);
  if (match != null && match.groupCount >= 1) {
    return match.group(1);
  }
  return null;
}

class BannerVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final bool isPlaying;
  final String? fallbackImageUrl;

  const BannerVideoPlayer({
    super.key,
    required this.videoUrl,
    this.isPlaying = true,
    this.fallbackImageUrl,
  });

  @override
  State<BannerVideoPlayer> createState() => _BannerVideoPlayerState();
}

class _BannerVideoPlayerState extends State<BannerVideoPlayer> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _muted = true; // Starts muted by default

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  @override
  void didUpdateWidget(BannerVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _controller?.dispose();
      _initPlayer();
    } else if (oldWidget.isPlaying != widget.isPlaying) {
      if (_initialized && _controller != null) {
        if (widget.isPlaying) {
          _controller!.play();
        } else {
          _controller!.pause();
        }
      }
    }
  }

  Future<void> _initPlayer() async {
    final cleanUrl = widget.videoUrl.trim();
    if (cleanUrl.isEmpty) return;

    final ytId = extractYouTubeId(cleanUrl);
    if (ytId != null) {
      return; // YouTube preview handle
    }

    try {
      final uri = Uri.tryParse(cleanUrl);
      if (uri != null && (uri.isScheme('http') || uri.isScheme('https'))) {
        _controller = VideoPlayerController.networkUrl(uri);
      } else {
        final file = File(cleanUrl);
        if (file.existsSync()) {
          _controller = VideoPlayerController.file(file);
        } else {
          if (mounted) setState(() => _hasError = true);
          return;
        }
      }

      await _controller!.initialize();
      await _controller!.setVolume(_muted ? 0.0 : 1.0); // Muted by default, unmuted on toggle
      await _controller!.setLooping(true); // Looping
      if (widget.isPlaying) {
        await _controller!.play(); // Autoplay
      }
      if (mounted) setState(() => _initialized = true);
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ytId = extractYouTubeId(widget.videoUrl);
    if (ytId != null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.network(
              'https://img.youtube.com/vi/$ytId/hqdefault.jpg',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => Container(
                color: AppTheme.card(context),
                child: Icon(Icons.video_library_rounded, size: 48, color: AppTheme.borderColor(context)),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.borderColor(context),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.play_arrow_rounded, color: AppTheme.onAccent(context), size: 28),
            ),
          ],
        ),
      );
    }

    if (_hasError || _controller == null) {
      if (widget.fallbackImageUrl != null && widget.fallbackImageUrl!.isNotEmpty) {
        return buildProductImage(widget.fallbackImageUrl, context: context, fit: BoxFit.cover);
      }
      return Container(
        color: AppTheme.card(context),
        child: Center(
          child: Icon(Icons.movie_creation_outlined, size: 48, color: AppTheme.borderColor(context)),
        ),
      );
    }

    if (!_initialized) {
      return Container(
        color: AppTheme.card(context),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.borderColor(context)),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: GestureDetector(
              onTap: () {
                setState(() => _muted = !_muted);
                _controller?.setVolume(_muted ? 0.0 : 1.0);
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _muted ? Icons.volume_off : Icons.volume_up,
                  size: 20,
                  color: AppTheme.borderColor(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}