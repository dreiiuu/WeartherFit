// WeartherFit – spacing, corner radius and shadow (same as Figma "Layout").
import 'package:material_ui/material_ui.dart';

class Space {
  Space._();
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Left/right padding of every screen.
  static const double screen = 20;
}

class Radii {
  Radii._();
  static const input = BorderRadius.all(Radius.circular(12));
  static const card = BorderRadius.all(Radius.circular(16));
  static const sheet = BorderRadius.vertical(top: Radius.circular(24));
}

class Shadows {
  Shadows._();

  /// "Elevation/Card" in Figma: y 2, blur 8, 6% black.
  static const card = [
    BoxShadow(color: Color(0x0F1C1A1A), blurRadius: 8, offset: Offset(0, 2)),
  ];
}

/// Vertical gap.
SizedBox gap(double h) => SizedBox(height: h);

/// Horizontal gap.
SizedBox hgap(double w) => SizedBox(width: w);
