// Add item – Confirm colors (lighting can shift colors, so the user can fix them).
import 'package:material_ui/material_ui.dart';

import '../../models/clothing_item.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import '../../widgets/garment.dart';
import 'tag_details_screen.dart';

class ConfirmColorsScreen extends StatefulWidget {
  final ClothingItem draft;
  const ConfirmColorsScreen({super.key, required this.draft});

  @override
  State<ConfirmColorsScreen> createState() => _ConfirmColorsScreenState();
}

class _ConfirmColorsScreenState extends State<ConfirmColorsScreen> {
  late final Color _original = widget.draft.color;
  late double _lightness = HSLColor.fromColor(_original).lightness;

  void _adjust(double v) {
    setState(() {
      _lightness = v;
      widget.draft.color = HSLColor.fromColor(_original).withLightness(v).toColor();
    });
  }

  String get _hex => hexOf(widget.draft.color).toUpperCase();

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return FlowScaffold(
      title: 'Check the colors',
      actions: [
        PrimaryButton(
          label: 'Looks right',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TagDetailsScreen(item: d, isNew: true)),
          ),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Retake photo')),
      ],
      children: [
        GarmentPhoto(item: d, height: 220, garmentSize: 170),
        gap(20),
        Text('We found this color', style: AppText.subtitle),
        gap(12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: Radii.input,
            border: Border.all(color: AppColors.accent, width: 2),
          ),
          child: Row(
            children: [
              ColorDot(color: d.color, size: 28),
              hgap(10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.colorName, style: AppText.label),
                  Text(_hex, style: AppText.captionMuted),
                ],
              ),
            ],
          ),
        ),
        gap(16),
        WfCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lighting off? Drag to fix ${d.colorName}', style: AppText.captionMuted),
              Slider(
                value: _lightness.clamp(0.05, 0.95),
                min: 0.05,
                max: 0.95,
                onChanged: _adjust,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
