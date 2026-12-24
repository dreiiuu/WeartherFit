// WeartherFit – hex codes and color names.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:weartherfit/data/sample_closet.dart';
import 'package:weartherfit/logic/color_tools.dart';

void main() {
  test('reads hex codes with or without #, any case, and the short form', () {
    expect(parseHex('#1F3361'), const Color(0xFF1F3361));
    expect(parseHex('1f3361'), const Color(0xFF1F3361));
    expect(parseHex(' #FFF '), const Color(0xFFFFFFFF));
  });

  test('rejects unfinished or invalid hex codes', () {
    for (final bad in ['', '#', '#1F33', '#GGGGGG', '#1F33611', 'navy']) {
      expect(parseHex(bad), isNull, reason: bad);
    }
  });

  test('sample clothes get the same names we gave them by hand', () {
    for (final item in sampleCloset()) {
      expect(colorNameFor(item.color), item.colorName, reason: item.name);
    }
  });

  test('names common colors', () {
    expect(colorNameFor(const Color(0xFFFFFFFF)), 'White');
    expect(colorNameFor(const Color(0xFF000000)), 'Black');
    expect(colorNameFor(const Color(0xFFD32F2F)), 'Red');
  });
}
