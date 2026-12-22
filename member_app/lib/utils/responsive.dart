import 'package:flutter/material.dart';

/// Responsive helper for UrbanNest Flutter App
class R {
  static double w(BuildContext context) => MediaQuery.of(context).size.width;
  static double h(BuildContext context) => MediaQuery.of(context).size.height;
  static bool isSmall(BuildContext context) => w(context) < 360;

  /// Scales a spacing/size relative to a standard 390px-wide design viewport
  static double s(BuildContext context, double size) {
    final width = MediaQuery.of(context).size.width;
    final scale = (width / 390).clamp(0.85, 1.2);
    return size * scale;
  }
}
