// WeartherFit – tests for the photo dropper. Run: flutter test
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:weartherfit/logic/photo_pixels.dart';

const green = Color(0xFF2E7D32);
const skin = Color(0xFF9C6B4A);

/// A 20x10 photo: skin on the left half, a green polo on the right half.
Uint8List photo() {
  final out = Uint8List(20 * 10 * 4);
  for (var i = 0; i < 200; i++) {
    final v = (i % 20 < 10 ? skin : green).toARGB32();
    out.setAll(i * 4, [(v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF, 255]);
  }
  return out;
}

void main() {
  test('reads the color under the finger, not the biggest color', () {
    expect(colorAround(photo(), 20, 10, 4, 5), skin);
    expect(colorAround(photo(), 20, 10, 15, 5), green);
  });

  test('works at the very edge of the photo', () {
    expect(colorAround(photo(), 20, 10, 0, 0), skin);
    expect(colorAround(photo(), 20, 10, 19, 9), green);
  });

  test('one odd pixel does not change the color', () {
    final p = photo()..setAll((5 * 20 + 15) * 4, [255, 255, 255, 255]);
    expect(colorAround(p, 20, 10, 15, 5), green);
  });
}
