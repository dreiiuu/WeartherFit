// Dropper – slide a finger over the photo to pick a color from it.
// A round magnifier floats above the finger, so the finger never hides the spot.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../logic/color_tools.dart';
import '../../logic/photo_pixels.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';

/// Opens the dropper. Returns the chosen color, or null if cancelled.
Future<Color?> pickColorFromPhoto(BuildContext context, Uint8List photo) => Navigator.push<Color>(
      context,
      MaterialPageRoute(builder: (_) => PhotoDropperScreen(photo: photo)),
    );

class PhotoDropperScreen extends StatefulWidget {
  final Uint8List photo;
  const PhotoDropperScreen({super.key, required this.photo});

  @override
  State<PhotoDropperScreen> createState() => _PhotoDropperScreenState();
}

class _PhotoDropperScreenState extends State<PhotoDropperScreen> {
  ui.Image? _image;
  Uint8List? _pixels;
  bool _failed = false;

  /// The chosen spot, from 0 to 1 across and down the photo.
  Offset _spot = const Offset(0.5, 0.5);
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.photo);
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (!mounted || data == null) {
        image.dispose();
        if (mounted) setState(() => _failed = true);
        return;
      }
      setState(() {
        _image = image;
        _pixels = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Color _colorHere(ui.Image image, Uint8List pixels) => colorAround(
        pixels,
        image.width,
        image.height,
        (_spot.dx * (image.width - 1)).round(),
        (_spot.dy * (image.height - 1)).round(),
      );

  @override
  Widget build(BuildContext context) {
    final image = _image, pixels = _pixels;
    final color = image == null || pixels == null ? null : _colorHere(image, pixels);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(child: Text('Pick from photo', style: AppText.title)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.screen, 4, Space.screen, 12),
              child: Text(
                'Slide your finger over the clothing. Avoid shadows and shiny spots.',
                style: AppText.captionMuted,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                child: image == null || color == null
                    ? Center(
                        child: _failed
                            ? Text("Couldn't open this photo.", style: AppText.bodyMuted)
                            : const CircularProgressIndicator(),
                      )
                    : _photo(image, color),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.screen, 16, Space.screen, 24),
              child: Column(
                children: [
                  if (color != null) ...[
                    Row(
                      children: [
                        ColorDot(color: color, size: 40),
                        hgap(12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(colorNameFor(color), style: AppText.label),
                            Text(hexOf(color).toUpperCase(), style: AppText.captionMuted),
                          ],
                        ),
                      ],
                    ),
                    gap(16),
                  ],
                  PrimaryButton(
                    label: 'Use this color',
                    onPressed: color == null ? null : () => Navigator.pop(context, color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photo(ui.Image image, Color color) => LayoutBuilder(
        builder: (context, box) {
          // Show the whole photo, centered, without stretching it.
          final scale = math.min(box.maxWidth / image.width, box.maxHeight / image.height);
          final size = Size(image.width * scale, image.height * scale);
          final corner = Offset(
            (box.maxWidth - size.width) / 2,
            (box.maxHeight - size.height) / 2,
          );

          void moveTo(Offset finger) => setState(() {
                _dragging = true;
                _spot = Offset(
                  ((finger.dx - corner.dx) / size.width).clamp(0.0, 1.0),
                  ((finger.dy - corner.dy) / size.height).clamp(0.0, 1.0),
                );
              });
          void letGo() => setState(() => _dragging = false);

          return Semantics(
            label: 'Your photo. Slide to pick a color.',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) => moveTo(d.localPosition),
              onPanUpdate: (d) => moveTo(d.localPosition),
              onPanEnd: (_) => letGo(),
              onPanCancel: letGo,
              child: CustomPaint(
                size: Size(box.maxWidth, box.maxHeight),
                painter: _DropperPainter(
                  image: image,
                  frame: corner & size,
                  spot: _spot,
                  color: color,
                  magnify: _dragging,
                ),
              ),
            ),
          );
        },
      );
}

class _DropperPainter extends CustomPainter {
  final ui.Image image;
  final Rect frame; // where the photo is drawn
  final Offset spot;
  final Color color;
  final bool magnify;
  const _DropperPainter({
    required this.image,
    required this.frame,
    required this.spot,
    required this.color,
    required this.magnify,
  });

  static const _lens = 52.0; // radius of the magnifier
  static const _above = 96.0; // how far it floats from the finger
  static const _zoom = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final whole = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(frame, const Radius.circular(12)));
    canvas.drawImageRect(image, whole, frame, Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();

    final at = Offset(
      frame.left + spot.dx * frame.width,
      frame.top + spot.dy * frame.height,
    );
    _ring(canvas, at, 11, color, fill: false);
    if (!magnify) return;

    // Above the finger, or below it near the top. Always inside the area.
    final y = at.dy - _above - _lens >= 0 ? at.dy - _above : at.dy + _above;
    final center = Offset(at.dx.clamp(_lens + 8, math.max(_lens + 8, size.width - _lens - 8)), y);
    final circle = Rect.fromCircle(center: center, radius: _lens);
    canvas.save();
    canvas.clipPath(Path()..addOval(circle));
    canvas.drawRect(circle, Paint()..color = AppColors.subtle);
    // The same photo, bigger, moved so the chosen spot is in the middle.
    canvas.drawImageRect(
      image,
      whole,
      Rect.fromLTWH(
        center.dx - spot.dx * frame.width * _zoom,
        center.dy - spot.dy * frame.height * _zoom,
        frame.width * _zoom,
        frame.height * _zoom,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    _ring(canvas, center, _lens, color, width: 8);
    _ring(canvas, center, 7, color, fill: false);
  }

  /// A colored ring with a white and dark edge, visible on any photo.
  void _ring(Canvas canvas, Offset c, double radius, Color color,
      {double width = 3, bool fill = true}) {
    Paint line(Color c, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..color = c
      ..strokeWidth = w;
    canvas.drawCircle(c, radius, line(const Color(0x66000000), width + 4));
    canvas.drawCircle(c, radius, line(const Color(0xFFFFFFFF), width + 2));
    if (fill) canvas.drawCircle(c, radius, line(color, width));
  }

  @override
  bool shouldRepaint(_DropperPainter old) =>
      old.spot != spot || old.magnify != magnify || old.frame != frame || old.image != image;
}
