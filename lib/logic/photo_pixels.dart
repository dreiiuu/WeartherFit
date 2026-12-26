// WeartherFit – reads the color at one spot of a photo.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

/// The usual color around pixel (x, y), from raw RGBA pixels.
///
/// Uses the middle value of a small area instead of a single pixel, so camera
/// grain or one loose thread doesn't change the answer.
Color colorAround(Uint8List rgba, int width, int height, int x, int y, {int reach = 3}) {
  final red = <int>[], green = <int>[], blue = <int>[];
  for (var py = math.max(0, y - reach); py <= math.min(height - 1, y + reach); py++) {
    for (var px = math.max(0, x - reach); px <= math.min(width - 1, x + reach); px++) {
      final i = (py * width + px) * 4;
      red.add(rgba[i]);
      green.add(rgba[i + 1]);
      blue.add(rgba[i + 2]);
    }
  }
  int middle(List<int> v) => (v..sort())[v.length ~/ 2];
  return Color(0xFF000000 | middle(red) << 16 | middle(green) << 8 | middle(blue));
}
