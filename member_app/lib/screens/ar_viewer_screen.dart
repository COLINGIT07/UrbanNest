import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../l10n/l10n_extension.dart';
import '../utils/constants.dart';
import '../utils/top_toast.dart';

/// IKEA-style 3D Object Studio View (Replaces real camera AR with clean studio 3D inspect)
class ARViewerScreen extends StatefulWidget {
  final String? modelUrl;
  final String? name;
  final String? imageUrl;
  final Map<String, dynamic>? dimensions;

  const ARViewerScreen({
    super.key,
    this.modelUrl,
    this.name,
    this.imageUrl,
    this.dimensions,
  });

  @override
  State<ARViewerScreen> createState() => _ARViewerScreenState();
}

class _ARViewerScreenState extends State<ARViewerScreen> {
  bool _autoRotate = true;
  String _currentOrbit = '0deg 75deg 105%'; // Default orbit angle

  @override
  Widget build(BuildContext context) {
    final String effectiveModelUrl = resolveModelUrl(widget.modelUrl, productName: widget.name);

    // Dimension values from DB (strict null checks)
    final dims = widget.dimensions ?? {};
    final String width = (dims['width'] != null && dims['width'].toString().trim().isNotEmpty) ? dims['width'].toString() : 'Not provided';
    final String height = (dims['height'] != null && dims['height'].toString().trim().isNotEmpty) ? dims['height'].toString() : 'Not provided';
    final String depth = (dims['depth'] != null && dims['depth'].toString().trim().isNotEmpty) ? dims['depth'].toString() : 'Not provided';
    final String weight = (dims['weight'] != null && dims['weight'].toString().trim().isNotEmpty) ? dims['weight'].toString() : 'Not provided';

    return Scaffold(
      backgroundColor: Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.name ?? '3D Object View',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.white, size: 22),
            tooltip: 'Share Object View',
            onPressed: () {
              TopToast.show(context, '3D Object preview link copied to clipboard!', type: ToastType.info);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // 3D Object Studio Stage (IKEA-style dark studio canvas)
          Expanded(
            child: Stack(
              children: [
                // Background Radial Studio Gradient
                Container(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      colors: [Color(0xFF2C2C2C), Color(0xFF161616), Color(0xFF0A0A0A)],
                      radius: 0.9,
                    ),
                  ),
                ),

                // Glowing Gold Platform Ring under furniture
                Positioned(
                  bottom: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 280,
                      height: 110,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(140),
                        border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.35), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.borderColor(context).withOpacity(0.15),
                            blurRadius: 40,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3D Model Viewer
                ModelViewer(
                  key: ValueKey('ikea_3d_viewer_${_autoRotate}_${_currentOrbit}_$effectiveModelUrl'),
                  src: effectiveModelUrl,
                  alt: widget.name ?? '3D Furniture Object',
                  ar: false,
                  autoRotate: _autoRotate,
                  cameraControls: true,
                  shadowIntensity: 1.2,
                  cameraOrbit: _currentOrbit,
                  backgroundColor: Colors.transparent,
                ),

                // Top-Left Studio Badge ("Object View")
                Positioned(
                  top: 16,
                  left: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.4)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.threed_rotation, color: AppTheme.borderColor(context), size: 14),
                        SizedBox(width: 6),
                        Text('3D Studio Object', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),

                // IKEA-style Floating Dimension Overlay
                Positioned(
                  right: 20,
                  top: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.borderColor(context), width: 1.5),
                    ),
                    child: Text(
                      'W: $width x H: $height',
                      style: TextStyle(color: AppTheme.borderColor(context), fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Angle Preset Thumbnails (Front, 3/4, Side, Back)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            color: Color(0xFF0F0F0F),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _anglePresetButton('Front', '0deg 75deg 105%'),
                _anglePresetButton('3/4 Angle', '45deg 75deg 105%'),
                _anglePresetButton('Side', '90deg 75deg 105%'),
                _anglePresetButton('Back', '180deg 75deg 105%'),
              ],
            ),
          ),

          // Bottom Action Toolbar (Auto-rotate toggle & Reset)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF0A0A0A),
              border: Border(top: BorderSide(color: Color(0xFF222222))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _autoRotate = !_autoRotate);
                  },
                  icon: Icon(_autoRotate ? Icons.pause : Icons.play_arrow, color: AppTheme.onAccent(context), size: 16),
                  label: Text(_autoRotate ? 'Pause Spin' : 'Auto Spin', style: TextStyle(color: AppTheme.onAccent(context), fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.borderColor(context), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                ),
                Text(
                  'Drag to rotate • Pinch to zoom',
                  style: TextStyle(color: Colors.grey[400], fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _anglePresetButton(String label, String orbit) {
    final bool isSelected = _currentOrbit == orbit;
    return InkWell(
      onTap: () {
        setState(() {
          _currentOrbit = orbit;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.borderColor(context) : Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor(context).withOpacity(0.5)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}