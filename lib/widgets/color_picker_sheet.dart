// WeartherFit – color picker: a shade square plus a rainbow bar.
import 'package:material_ui/material_ui.dart';

import '../logic/color_tools.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'common.dart';

/// Opens the picker. Returns the chosen color, or null if cancelled.
Future<Color?> showColorPickerSheet(BuildContext context, Color initial) =>
    showModalBottomSheet<Color>(
      context: context,
      isScrollControlled: true,
      enableDrag: false, // dragging inside the square must not close the sheet
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
      builder: (_) => _ColorPickerSheet(initial: initial),
    );

class _ColorPickerSheet extends StatefulWidget {
  final Color initial;
  const _ColorPickerSheet({required this.initial});

  @override
  State<_ColorPickerSheet> createState() => _ColorPickerSheetState();
}

class _ColorPickerSheetState extends State<_ColorPickerSheet> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial);

  static final _rainbow = [
    for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h % 360.0, 1, 1).toColor(),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.screen, 20, Space.screen, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pick a color', style: AppText.title),
            gap(16),
            // Left–right: how vivid. Top–bottom: how dark.
            _DragArea(
              height: 200,
              marker: Offset(_hsv.saturation, 1 - _hsv.value),
              markerColor: color,
              onDrag: (p) => setState(
                () => _hsv = _hsv.withSaturation(p.dx).withValue(1 - p.dy),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.white,
                    HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(),
                  ]),
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xFF000000)],
                    ),
                  ),
                ),
              ),
            ),
            gap(16),
            _DragArea(
              height: 28,
              marker: Offset(_hsv.hue / 360, 0.5),
              markerColor: HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(),
              onDrag: (p) => setState(
                () => _hsv = _hsv.withHue((p.dx * 360).clamp(0.0, 359.9)),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(colors: _rainbow)),
              ),
            ),
            gap(16),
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
            gap(20),
            PrimaryButton(
              label: 'Use this color',
              onPressed: () => Navigator.pop(context, color),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A box you can tap or drag in. Reports the position as 0–1 on both axes.
class _DragArea extends StatelessWidget {
  final double height;
  final Offset marker;
  final Color markerColor;
  final ValueChanged<Offset> onDrag;
  final Widget child;
  const _DragArea({
    required this.height,
    required this.marker,
    required this.markerColor,
    required this.onDrag,
    required this.child,
  });

  static const _markerSize = 24.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          void report(Offset p) => onDrag(Offset(
                (p.dx / width).clamp(0.0, 1.0),
                (p.dy / height).clamp(0.0, 1.0),
              ));
          return GestureDetector(
            onPanDown: (d) => report(d.localPosition),
            onPanUpdate: (d) => report(d.localPosition),
            child: SizedBox(
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipRRect(borderRadius: Radii.input, child: child),
                  ),
                  Positioned(
                    left: marker.dx * width - _markerSize / 2,
                    top: marker.dy * height - _markerSize / 2,
                    child: Container(
                      width: _markerSize,
                      height: _markerSize,
                      decoration: BoxDecoration(
                        color: markerColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 4)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
