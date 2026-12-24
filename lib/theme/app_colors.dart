// WeartherFit – colors (same values as the Figma "Color" variables).
import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Backgrounds
  static const canvas = Color(0xFFFAF8F5); // bg/canvas
  static const surface = Color(0xFFFFFFFF); // bg/surface (cards)
  static const subtle = Color(0xFFF1EEEA); // bg/subtle (photo wells, toggles)

  // Text
  static const textPrimary = Color(0xFF1C1B1A);
  static const textSecondary = Color(0xFF6B6661);
  static const onAccent = Color(0xFFFFFFFF);

  // Accent (the only bright UI color – clothing colors should stand out)
  static const accent = Color(0xFF1F6F6B);
  static const accentSubtle = Color(0xFFE3F0EF);

  static const border = Color(0xFFE6E1DB);

  // Status
  static const heat = Color(0xFFC9761C);
  static const heatSubtle = Color(0xFFFBEEDD);
  static const cool = Color(0xFF3D6FA8);
  static const coolSubtle = Color(0xFFE6EEF7);
  static const error = Color(0xFFB3413B);
}

/// "#RRGGBB" for a color (used to build SVG strings).
String hexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
