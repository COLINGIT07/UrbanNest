import 'package:flutter/material.dart';

class AppPalette {
  final String name;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color accent;
  final Color onAccent;

  const AppPalette({
    required this.name,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
  });

  bool get isDark => brightness == Brightness.dark;
}

class AppThemeColors extends ThemeExtension<AppThemeColors> {
  final Color surface;
  final Color border;
  final Color textMuted;
  final Color accent;
  final Color onAccent;

  const AppThemeColors({
    required this.surface,
    required this.border,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
  });

  @override
  AppThemeColors copyWith({
    Color? surface,
    Color? border,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
  }) {
    return AppThemeColors(
      surface: surface ?? this.surface,
      border: border ?? this.border,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}

class AppPalettes {
  static const List<AppPalette> darkPalettes = [
    AppPalette(
      name: 'Classic Gold',
      brightness: Brightness.dark,
      background: Color(0xFF0F0F0F),
      surface: Color(0xFF1A1A1A),
      border: Color(0xFFD4AF37),
      textPrimary: Colors.white,
      textMuted: Colors.grey,
      accent: Color(0xFFD4AF37),
      onAccent: Colors.black,
    ),
    AppPalette(
      name: 'Emerald Night',
      brightness: Brightness.dark,
      background: Color(0xFF0D1411),
      surface: Color(0xFF16201B),
      border: Color(0xFF2A4A3C),
      textPrimary: Color(0xFFF1F7F4),
      textMuted: Color(0xFF9DB3A8),
      accent: Color(0xFF3DDC97),
      onAccent: Color(0xFF06281A),
    ),
    AppPalette(
      name: 'Ocean Blue',
      brightness: Brightness.dark,
      background: Color(0xFF0A101C),
      surface: Color(0xFF121B2D),
      border: Color(0xFF2B4270),
      textPrimary: Color(0xFFEEF3FF),
      textMuted: Color(0xFF9FB0D1),
      accent: Color(0xFF5B9DFF),
      onAccent: Color(0xFF04132E),
    ),
    AppPalette(
      name: 'Rose Plum',
      brightness: Brightness.dark,
      background: Color(0xFF170E15),
      surface: Color(0xFF231520),
      border: Color(0xFF5A2E4D),
      textPrimary: Color(0xFFFBEFF6),
      textMuted: Color(0xFFC9A8BC),
      accent: Color(0xFFF472B6),
      onAccent: Color(0xFF3A0A25),
    ),
  ];

  static const List<AppPalette> lightPalettes = [
    AppPalette(
      name: 'Terracotta',
      brightness: Brightness.light,
      background: Color(0xFFFBF7F2),
      surface: Color(0xFFFFFFFF),
      border: Color(0xFFE8D9CC),
      textPrimary: Color(0xFF2A1F1A),
      textMuted: Color(0xFF6E5B50),
      accent: Color(0xFFB4481F),
      onAccent: Color(0xFFFFFFFF),
    ),
    AppPalette(
      name: 'Forest',
      brightness: Brightness.light,
      background: Color(0xFFF6F9F7),
      surface: Color(0xFFFFFFFF),
      border: Color(0xFFCFE0D6),
      textPrimary: Color(0xFF12261C),
      textMuted: Color(0xFF4F6A5C),
      accent: Color(0xFF1F7A52),
      onAccent: Color(0xFFFFFFFF),
    ),
    AppPalette(
      name: 'Ocean Light',
      brightness: Brightness.light,
      background: Color(0xFFF4F8FF),
      surface: Color(0xFFFFFFFF),
      border: Color(0xFFD3E0F5),
      textPrimary: Color(0xFF10213D),
      textMuted: Color(0xFF4C6285),
      accent: Color(0xFF1F5FD1),
      onAccent: Color(0xFFFFFFFF),
    ),
  ];

  static AppPalette getByName(String name) {
    for (var p in darkPalettes) {
      if (p.name == name) return p;
    }
    for (var p in lightPalettes) {
      if (p.name == name) return p;
    }
    return darkPalettes[0];
  }
}
