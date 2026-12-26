// WeartherFit – color helpers: read a typed hex code, and name a color.
import 'dart:math' as math;
import 'dart:ui';

/// "#1F3361", "1f3361" or the short form "#FFF" → a color.
/// Returns null if it isn't a complete, valid hex code.
Color? parseHex(String text) {
  var h = text.trim().replaceFirst('#', '');
  if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(h)) return null;
  return Color(0xFF000000 | int.parse(h, radix: 16));
}

/// Clothing colors, each with one or more reference shades.
/// The outfit picker uses these names to tell which colors are neutral.
const _namedColors = <String, List<int>>{
  'White': [0xFFFFFF, 0xF7F5F0],
  'Cream': [0xEDE3D1, 0xFFF8DC],
  'Beige': [0xD4C2A3, 0xE3D0B0],
  'Khaki': [0xC2A878, 0xCCB58C],
  'Gray': [0x9A9A9A, 0x7A7A7A, 0xBDBDBD, 0x555555],
  'Black': [0x000000, 0x222222],
  'Navy': [0x1F3361, 0x14213D, 0x000080],
  'Indigo': [0x2B3A55],
  'Blue': [0x2F6FC4, 0x1E4FD8, 0x3B5FA0],
  'Light blue': [0xA9C4E0, 0x8FA6C4, 0x87CEEB],
  'Teal': [0x1F6F6B, 0x2A9D8F],
  'Green': [0x2E7D32, 0x4CAF50, 0x1B4D2B],
  'Mint': [0xB5E2C4],
  'Olive': [0x6B7345, 0x5C6340],
  'Yellow': [0xF2C230, 0xFFEB3B],
  'Orange': [0xE8792B, 0xFF9800],
  'Red': [0xC62828, 0xF44336],
  'Maroon': [0x73212B, 0x5A1620],
  'Pink': [0xF2A6B8, 0xE66A93],
  'Purple': [0x6A3D9A, 0x9C27B0],
  'Lavender': [0xC3B1E1],
  'Brown': [0x6B4226, 0x8B5E3C],
};

/// The closest clothing color name, compared the way eyes see color (CIELAB).
String colorNameFor(Color color) {
  final target = _lab(color.toARGB32());
  var best = 'Gray';
  var bestDistance = double.infinity;
  _namedColors.forEach((name, shades) {
    for (final shade in shades) {
      final c = _lab(shade);
      final d = math.pow(target.$1 - c.$1, 2) +
          math.pow(target.$2 - c.$2, 2) +
          math.pow(target.$3 - c.$3, 2);
      if (d < bestDistance) {
        bestDistance = d.toDouble();
        best = name;
      }
    }
  });
  return best;
}

/// CIELAB: how light it is (0–100), then green–red, then blue–yellow.
(double, double, double) labOf(Color color) => _lab(color.toARGB32());

(double, double, double) _lab(int rgb) {
  double linear(int v) {
    final c = v / 255;
    return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;

  final r = linear((rgb >> 16) & 0xFF);
  final g = linear((rgb >> 8) & 0xFF);
  final b = linear(rgb & 0xFF);
  final x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047);
  final y = f(0.2126 * r + 0.7152 * g + 0.0722 * b);
  final z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883);
  return (116 * y - 16, 500 * (x - y), 200 * (y - z));
}
