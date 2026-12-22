import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../l10n/l10n_extension.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/l10n_helpers.dart';
import '../utils/top_toast.dart';

/// Interactive 3D & 360° Ergonomic Armchair Viewer with Color Switcher & Angle Presets
class Model3DScreen extends StatefulWidget {
  final int? productId;
  final String? modelUrl;
  final String? name;
  final String? imageUrl;
  final Map<String, dynamic>? dimensions;
  final List<dynamic>? galleryImages;
  final List<dynamic>? colors;
  final String? initialColorName;

  const Model3DScreen({
    super.key,
    this.productId,
    this.modelUrl,
    this.name,
    this.imageUrl,
    this.dimensions,
    this.galleryImages,
    this.colors,
    this.initialColorName,
  });

  @override
  State<Model3DScreen> createState() => _Model3DScreenState();
}

class _Model3DScreenState extends State<Model3DScreen> {
  bool _isFavorite = false;
  bool _autoRotate = false;
  bool _hasError = false;
  int _modelReloadKey = 0;
  String _selectedAngle = 'front';
  String _currentOrbit = '0deg 75deg 105%';
  late String _selectedColorName;

  final List<Map<String, dynamic>> defaultColorVariants = [
    {
      'name': 'Ruby Red',
      'color': Color(0xFFE53935),
      'image': 'https://images.unsplash.com/photo-1567538096630-e0c55bd6374c?w=600',
    },
    {
      'name': 'Emerald Green',
      'color': Color(0xFF2E7D32),
      'image': 'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=600',
    },
    {
      'name': 'Royal Blue',
      'color': Color(0xFF1565C0),
      'image': 'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=600',
    },
    {
      'name': 'Charcoal Black',
      'color': Color(0xFF212121),
      'image': 'https://images.unsplash.com/photo-1580481072645-022f9a6d8310?w=600',
    },
    {
      'name': 'Velvet Mustard',
      'color': Color(0xFFFBC02D),
      'image': 'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=600',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialColorName != null && widget.initialColorName!.trim().isNotEmpty) {
      _selectedColorName = widget.initialColorName!;
    } else if (widget.colors != null && widget.colors!.isNotEmpty && widget.colors![0] is Map && widget.colors![0]['name'] != null) {
      _selectedColorName = widget.colors![0]['name'].toString();
    } else {
      _selectedColorName = 'Ruby Red';
    }
    _checkWishlist();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _checkWishlist() async {
    if (widget.productId == null) return;
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    if (auth.isLoggedIn) {
      final wish = await api.isProductWishlisted(
        auth.userId,
        widget.productId!,
        userEmail: auth.user?['email']?.toString(),
      );
      if (mounted) setState(() => _isFavorite = wish);
    }
  }

  Future<void> _toggleFavorite() async {
    if (widget.productId == null) {
      setState(() => _isFavorite = !_isFavorite);
      TopToast.show(context, _isFavorite ? context.l10n.addedToWishlist : context.l10n.removedFromWishlist, type: ToastType.info);
      return;
    }
    final auth = Provider.of<AuthService>(context, listen: false);
    final api = Provider.of<ApiService>(context, listen: false);
    if (!auth.isLoggedIn) {
      TopToast.show(context, context.l10n.pleaseLoginWishlist, type: ToastType.warning);
      return;
    }
    final res = await api.toggleWishlist(
      auth.userId,
      widget.productId!,
      userEmail: auth.user?['email']?.toString(),
    );
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() => _isFavorite = res['isWishlisted'] == true);
      TopToast.show(
        context,
        _isFavorite ? context.l10n.addedToWishlist : context.l10n.removedFromWishlist,
        type: _isFavorite ? ToastType.success : ToastType.info,
      );
    } else {
      TopToast.show(context, context.l10n.failedToUpdateWishlist, type: ToastType.error);
    }
  }

  void _setAngle(String angle, String orbit) {
    setState(() {
      _selectedAngle = angle;
      _currentOrbit = orbit;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<dynamic> rawColors = (widget.colors != null && widget.colors!.isNotEmpty)
        ? widget.colors!
        : defaultColorVariants;

    List<dynamic> availableColors = [];
    Set<String> seen = {};
    for (var c in rawColors) {
      if (c is Map) {
        final name = (c['name'] ?? '').toString().trim().toLowerCase();
        final img = (c['image'] ?? '').toString().trim();
        final key = '$name|$img';
        if (!seen.contains(key)) {
          seen.add(key);
          availableColors.add(c);
        }
      } else {
        availableColors.add(c);
      }
    }
    if (availableColors.isEmpty) availableColors = defaultColorVariants;

    // Find active color item
    dynamic activeColorMatch;
    if (widget.colors != null && widget.colors!.isNotEmpty) {
      activeColorMatch = widget.colors!.firstWhere(
        (c) => c is Map && c['name'] == _selectedColorName,
        orElse: () => widget.colors![0],
      );
    }

    final activeColorObj = defaultColorVariants.firstWhere(
      (c) => c['name'] == _selectedColorName,
      orElse: () => defaultColorVariants[0],
    );
    final activeColor = activeColorObj['color'] as Color;

    // Resolve model URL for selected color variant (if specific GLB link is provided), else fallback to main modelUrl
    String activeGlbUrl = widget.modelUrl ?? '';
    if (activeColorMatch is Map &&
        activeColorMatch['glb_url'] != null &&
        activeColorMatch['glb_url'].toString().trim().isNotEmpty) {
      activeGlbUrl = resolveModelUrl(
        activeColorMatch['glb_url'].toString(),
        productName: widget.name,
      );
    } else {
      activeGlbUrl = resolveModelUrl(
        widget.modelUrl,
        productName: widget.name,
      );
    }

    // Use the bundled sofa model for sofa previews. Product records may still
    // contain legacy remote links that now return 404.
    if ((widget.name ?? '').toLowerCase().contains('sofa')) {
      activeGlbUrl = 'assets/models/sofa.glb';
    }
    final bool hasModel = activeGlbUrl.isNotEmpty && !activeGlbUrl.contains('none');

    // Dimension fields
    final dims = widget.dimensions ?? {};
    String withUnit(dynamic value, String unit, String fallback) {
      final raw = value?.toString().trim() ?? '';
      if (raw.isEmpty) return fallback;
      return RegExp(r'[a-zA-Z]').hasMatch(raw) ? raw : '$raw $unit';
    }

    final String width = withUnit(dims['width'], 'cm', '78 cm');
    final String height = withUnit(dims['height'], 'cm', '82 cm');
    final String depth = withUnit(dims['depth'], 'cm', '75 cm');
    final String weight = withUnit(dims['weight'], 'kg', '12.5 kg');

    const double circleSize = 310.0;

    return Container(
      decoration: AppTheme.backgroundDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppTheme.card(context),
          elevation: 0,
          title: Text(
            getLocalizedProductName(widget.name, context).isEmpty ? context.l10n.unknownProduct : getLocalizedProductName(widget.name, context),
            style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppTheme.borderColor(context)),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.redAccent : AppTheme.borderColor(context),
              ),
              tooltip: context.l10n.favorite,
              onPressed: _toggleFavorite,
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              children: [
                // Instruction Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  color: AppTheme.card(context),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.touch_app, color: AppTheme.borderColor(context), size: 16),
                          const SizedBox(width: 8),
                          Text(
                            context.l10n.dragRotateZoom,
                            style: TextStyle(color: AppTheme.subtext(context), fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.borderColor(context).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.6)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.threed_rotation, color: AppTheme.borderColor(context), size: 12),
                            SizedBox(width: 4),
                            Text('360°', style: TextStyle(color: AppTheme.borderColor(context), fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Interactive Color Switcher Bar in 3D Preview
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(context.l10n.colorOption(getLocalizedColorName(_selectedColorName, context)), style: TextStyle(color: AppTheme.subtext(context), fontSize: 12)),
                          
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: availableColors.map((c) {
                          final String cName = (c is Map && c['name'] != null) ? c['name'].toString() : 'Color';
                          final String? cColorImg = (c is Map && (c['color_image'] != null || c['swatch_image'] != null))
                              ? (c['color_image'] ?? c['swatch_image'])?.toString()
                              : null;
                          final isSelected = _selectedColorName == cName;
                          final Color swatchColor = (c is Map && c['color'] != null)
                              ? (c['color'] as Color)
                              : (cName.toLowerCase().contains('green')
                                  ? Color(0xFF2E7D32)
                                  : cName.toLowerCase().contains('blue')
                                      ? Color(0xFF1565C0)
                                      : cName.toLowerCase().contains('black')
                                          ? Color(0xFF212121)
                                          : cName.toLowerCase().contains('yellow') || cName.toLowerCase().contains('mustard')
                                              ? Color(0xFFFBC02D)
                                              : Color(0xFFE53935));

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedColorName = cName;
                              });
                              TopToast.show(context, context.l10n.switchedToColor(getLocalizedColorName(cName, context)), type: ToastType.info);
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? AppTheme.borderColor(context) : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (cColorImg != null && cColorImg.trim().isNotEmpty)
                                        buildProductImage(cColorImg, fit: BoxFit.cover)
                                      else
                                        Container(color: swatchColor),

                                      if (isSelected)
                                        Container(
                                          color: Colors.black26,
                                          child: const Center(
                                            child: Icon(Icons.check, size: 16, color: Colors.white),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 3D Canvas Stage inside Circle (Clean GLB rendering without hue filter)
                Center(
                  child: Container(
                    width: circleSize,
                    height: circleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.6), width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.borderColor(context).withOpacity(0.2),
                          blurRadius: 35,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  Color(0xFF2A2A2A),
                                  Color(0xFF141414),
                                  Color(0xFF0D0D0D),
                                ],
                                radius: 0.85,
                              ),
                            ),
                          ),
                          if (hasModel && !_hasError)
                            ModelViewer(
                              key: ValueKey('3d_viewer_${_currentOrbit}_${_selectedColorName}_${_modelReloadKey}_$activeGlbUrl'),
                              src: activeGlbUrl,
                              alt: widget.name ?? '3D Product Model',
                              ar: false,
                              cameraOrbit: _currentOrbit,
                              autoRotate: _autoRotate,
                              autoRotateDelay: 0,
                              cameraControls: true,
                              interactionPrompt: InteractionPrompt.auto,
                              shadowIntensity: 1.0,
                              backgroundColor: Colors.transparent,
                              javascriptChannels: {
                                JavascriptChannel(
                                  'ModelStatus',
                                  onMessageReceived: (message) {
                                    if (!mounted) return;
                                    setState(() => _hasError = message.message == 'error');
                                  },
                                ),
                              },
                              relatedJs: "const viewer = document.querySelector('model-viewer'); viewer.addEventListener('error', () => ModelStatus.postMessage('error')); viewer.addEventListener('load', () => ModelStatus.postMessage('loaded'));",
                            )
                          else
                            Image.network(
                              (activeColorMatch is Map && activeColorMatch['image'] != null && activeColorMatch['image'].toString().isNotEmpty)
                                  ? activeColorMatch['image'].toString()
                                  : (widget.imageUrl ?? activeColorObj['image']),
                              height: 180,
                              fit: BoxFit.cover,
                            ),
                          if (_hasError)
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 12,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.78),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text(
                                    context.l10n.modelCouldNotLoad,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                if (hasModel && _hasError)
                  Column(
                    children: [
                      Text(
                        context.l10n.modelCouldNotLoad,
                        style: TextStyle(color: AppTheme.subtext(context), fontSize: 12),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _hasError = false;
                          _modelReloadKey++;
                        }),
                        icon: const Icon(Icons.refresh),
                        label: Text(context.l10n.reloadModel),
                      ),
                    ],
                  ),

                // Angle Presets Buttons
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _angleBtn('front', context.l10n.angleFront, '0deg 75deg 105%'),
                      _angleBtn('threeQuarter', context.l10n.angleThreeQuarter, '45deg 75deg 105%'),
                      _angleBtn('side', context.l10n.angleSide, '90deg 75deg 105%'),
                      _angleBtn('back', context.l10n.angleBack, '180deg 75deg 105%'),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Product Dimensions Panel
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.card(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.productDimensions,
                        style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _dimBox(context.l10n.width, width)),
                          const SizedBox(width: 8),
                          Expanded(child: _dimBox(context.l10n.height, height)),
                          const SizedBox(width: 8),
                          Expanded(child: _dimBox(context.l10n.depth, depth)),
                          const SizedBox(width: 8),
                          Expanded(child: _dimBox(context.l10n.weight, weight)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _angleBtn(String key, String title, String orbit) {
    final isSelected = _selectedAngle == key;
    return GestureDetector(
      onTap: () => _setAngle(key, orbit),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.borderColor(context) : AppTheme.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppTheme.borderColor(context) : AppTheme.borderColor(context).withOpacity(0.3)),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? AppTheme.onAccent(context) : AppTheme.text(context),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _dimBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.bg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(color: AppTheme.text(context), fontWeight: FontWeight.bold, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: AppTheme.subtext(context), fontSize: 11, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
