// WeartherFit – finds the main color of the clothing in a photo.
//
// 1. Shrink the photo, so there are only a few thousand pixels to look at.
// 2. Look at the edges of the photo to learn the background color.
// 3. Drop pixels that look like the background.
// 4. Group what is left into 3 colors (k-means) and take the biggest group.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// The main clothing color, or null if the photo can't be read.
Future<ui.Color?> detectMainColor(Uint8List photo) async {
  try {
    final codec = await ui.instantiateImageCodec(photo, targetWidth: 72);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final color = data == null
        ? null
        : mainColorOf(data.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    codec.dispose();
    return color;
  } catch (_) {
    return null;
  }
}

/// Same, from raw RGBA pixels. Separate so it can be tested without a photo.
ui.Color? mainColorOf(Uint8List rgba, int width, int height) {
  if (width == 0 || height == 0) return null;

  List<int> pixel(int x, int y) {
    final i = (y * width + x) * 4;
    return [rgba[i], rgba[i + 1], rgba[i + 2]];
  }

  // Background: the outer ring of the photo.
  final ringX = math.max(1, width ~/ 16);
  final ringY = math.max(1, height ~/ 16);
  final edge = <List<int>>[];
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final onEdge =
          x < ringX || y < ringY || x >= width - ringX || y >= height - ringY;
      if (onEdge) edge.add(pixel(x, y));
    }
  }
  final background = [for (var c = 0; c < 3; c++) _median([for (final p in edge) p[c]])];
  final edgeMatches = edge.where((p) => _distance(p, background) < 45).length;
  final isPlain = edgeMatches > edge.length * 0.6;

  List<List<int>> area(double margin) => [
        for (var y = (height * margin).floor(); y < height * (1 - margin); y++)
          for (var x = (width * margin).floor(); x < width * (1 - margin); x++) pixel(x, y),
      ];

  // The clothing: anything unlike a plain background. If almost nothing is
  // left (a white shirt on a white sheet), trust the middle of the photo.
  var clothing = <List<int>>[];
  if (isPlain) {
    final inside = area(0.1);
    clothing = inside.where((p) => _distance(p, background) >= 45).toList();
    if (clothing.length < inside.length * 0.1) clothing = [];
  }
  if (clothing.isEmpty) clothing = area(0.3);
  if (clothing.isEmpty) return null;

  final c = _biggestGroup(clothing);
  return ui.Color.fromARGB(255, c[0], c[1], c[2]);
}

List<int> _biggestGroup(List<List<int>> pixels) {
  const groups = 3;
  final sorted = [...pixels]
    ..sort((a, b) => (a[0] + a[1] + a[2]).compareTo(b[0] + b[1] + b[2]));
  // Start from a dark, a middle and a light pixel.
  var centers = [
    for (var g = 0; g < groups; g++)
      [for (final v in sorted[(sorted.length * (2 * g + 1)) ~/ (2 * groups)]) v.toDouble()],
  ];
  var counts = List.filled(groups, 0);
  for (var round = 0; round < 12; round++) {
    final sums = [for (var g = 0; g < groups; g++) [0.0, 0.0, 0.0]];
    counts = List.filled(groups, 0);
    for (final p in pixels) {
      var best = 0;
      for (var g = 1; g < groups; g++) {
        if (_distance(p, centers[g]) < _distance(p, centers[best])) best = g;
      }
      counts[best]++;
      for (var c = 0; c < 3; c++) {
        sums[best][c] += p[c];
      }
    }
    centers = [
      for (var g = 0; g < groups; g++)
        counts[g] == 0 ? centers[g] : [for (final s in sums[g]) s / counts[g]],
    ];
  }
  var biggest = 0;
  for (var g = 1; g < groups; g++) {
    if (counts[g] > counts[biggest]) biggest = g;
  }
  return [for (final v in centers[biggest]) v.round()];
}

double _distance(List<num> a, List<num> b) {
  final r = a[0] - b[0], g = a[1] - b[1], bl = a[2] - b[2];
  return math.sqrt(r * r + g * g + bl * bl);
}

int _median(List<int> values) => (values..sort())[values.length ~/ 2];
