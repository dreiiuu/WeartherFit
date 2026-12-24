// WeartherFit – finding the clothing color, using small made-up "photos".
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:weartherfit/logic/color_detector.dart';
import 'package:weartherfit/logic/color_tools.dart';

/// A 40x40 photo: [item] in the middle, [background] around it.
Uint8List photoOf(Color Function(int x, int y) item, Color background) {
  final out = Uint8List(40 * 40 * 4);
  for (var y = 0; y < 40; y++) {
    for (var x = 0; x < 40; x++) {
      final inside = x >= 10 && x < 30 && y >= 8 && y < 32;
      final v = (inside ? item(x, y) : background).toARGB32();
      out.setAll((y * 40 + x) * 4, [(v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF, 255]);
    }
  }
  return out;
}

void main() {
  const white = Color(0xFFF5F5F2);
  const navy = Color(0xFF1F3361);

  String nameOf(Uint8List photo) => colorNameFor(mainColorOf(photo, 40, 40)!);

  test('ignores a plain background', () {
    expect(nameOf(photoOf((_, _) => navy, white)), 'Navy');
    expect(nameOf(photoOf((_, _) => const Color(0xFFC62828), const Color(0xFF6B4226))), 'Red');
  });

  test('a white shirt on a white sheet is still white', () {
    expect(nameOf(photoOf((_, _) => const Color(0xFFFFFFFF), white)), 'White');
  });

  test('a small print does not win over the shirt color', () {
    final photo = photoOf(
      (x, y) => x > 17 && x < 23 && y > 14 && y < 20 ? const Color(0xFFFFEB3B) : navy,
      white,
    );
    expect(nameOf(photo), 'Navy');
  });
}
