// Add item – Confirm colors (lighting can shift colors, so the user can fix them).
// Four ways to correct it: the light/dark slider, the color picker, a hex code,
// or the dropper, which takes the color straight from the photo.
// Also used to change the color of an item already in the closet.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../logic/color_tools.dart';
import '../../logic/type_guess.dart';
import '../../models/clothing_item.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/common.dart';
import '../../widgets/garment.dart';
import 'photo_dropper_screen.dart';
import 'tag_details_screen.dart';

class ConfirmColorsScreen extends StatefulWidget {
  final ClothingItem draft;
  final Uint8List? photo;
  final bool colorWasFound;
  final TypeGuess? guess;

  /// The saved item to change, or null when adding a new one.
  final ClothingItem? editing;
  const ConfirmColorsScreen({
    super.key,
    required this.draft,
    this.photo,
    this.colorWasFound = false,
    this.guess,
    this.editing,
  });

  @override
  State<ConfirmColorsScreen> createState() => _ConfirmColorsScreenState();
}

class _ConfirmColorsScreenState extends State<ConfirmColorsScreen> {
  /// The slider only makes this color lighter or darker.
  late Color _base = widget.draft.color;
  late double _lightness = HSLColor.fromColor(_base).lightness;
  late final _hexField = TextEditingController(text: _hex);
  bool _hexIsValid = true;

  String get _hex => hexOf(widget.draft.color).toUpperCase();

  @override
  void dispose() {
    _hexField.dispose();
    super.dispose();
  }

  void _setDraftColor(Color c) {
    widget.draft
      ..color = c
      ..colorName = colorNameFor(c);
    _hexIsValid = true;
  }

  void _onSlide(double v) => setState(() {
        _lightness = v;
        _setDraftColor(HSLColor.fromColor(_base).withLightness(v).toColor());
        _hexField.text = _hex;
      });

  void _useColor(Color c, {bool updateField = true}) => setState(() {
        _base = c;
        _lightness = HSLColor.fromColor(c).lightness;
        _setDraftColor(c);
        if (updateField) _hexField.text = _hex;
      });

  /// Applies the code as soon as all 6 characters are typed.
  void _onHexTyped(String text) {
    final c = text.replaceFirst('#', '').length == 6 ? parseHex(text) : null;
    if (c == null) {
      setState(() => _hexIsValid = false);
    } else {
      _useColor(c, updateField: false);
    }
  }

  /// Pressing Done also accepts the short form, like #FFF.
  void _onHexSubmitted(String text) {
    final c = parseHex(text);
    if (c != null) _useColor(c);
  }

  Future<void> _openPicker() async {
    FocusScope.of(context).unfocus();
    final c = await showColorPickerSheet(context, widget.draft.color);
    if (c != null && mounted) _useColor(c);
  }

  Future<void> _openDropper(Uint8List photo) async {
    FocusScope.of(context).unfocus();
    final c = await pickColorFromPhoto(context, photo);
    if (c != null && mounted) _useColor(c);
  }

  void _done() {
    final d = widget.draft;
    final saved = widget.editing;
    if (saved != null) {
      appState.update(() => saved
        ..color = d.color
        ..colorName = d.colorName);
      Navigator.pop(context);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TagDetailsScreen(
          item: d,
          isNew: true,
          photo: widget.photo,
          guess: widget.guess,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final photo = widget.photo;
    final editing = widget.editing != null;
    return FlowScaffold(
      title: editing ? 'Change the color' : 'Check the colors',
      actions: [
        PrimaryButton(
          label: editing ? 'Save color' : 'Looks right',
          onPressed: _hexIsValid ? _done : null,
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(editing ? 'Cancel' : (photo == null ? 'Back' : 'Retake photo'))),
      ],
      children: [
        GarmentPhoto(item: d, height: 220, garmentSize: 170, unsavedPhoto: widget.photo),
        if (photo != null) ...[
          gap(12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openDropper(photo),
              icon: const Icon(Icons.colorize, size: 20),
              label: const Text('Pick the color from the photo'),
            ),
          ),
        ],
        gap(20),
        Text(
          editing
              ? 'Current color'
              : (widget.colorWasFound ? 'We found this color' : 'What color is it?'),
          style: AppText.subtitle,
        ),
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
              Expanded(child: Text(d.colorName, style: AppText.label)),
              SizedBox(
                width: 104,
                child: TextField(
                  controller: _hexField,
                  onChanged: _onHexTyped,
                  onSubmitted: _onHexSubmitted,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  textAlign: TextAlign.center,
                  style: AppText.label,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                    LengthLimitingTextInputFormatter(7),
                  ],
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '#1F3361',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: Radii.input,
                      borderSide: BorderSide(
                        color: _hexIsValid ? AppColors.border : AppColors.error,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: Radii.input,
                      borderSide: BorderSide(
                        color: _hexIsValid ? AppColors.accent : AppColors.error,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Pick a color',
                icon: const Icon(Icons.palette_outlined, color: AppColors.accent),
                onPressed: _openPicker,
              ),
            ],
          ),
        ),
        gap(8),
        Text(
          _hexIsValid
              ? 'Know the exact color? Type its hex code, or tap the palette.'
              : 'Enter 6 characters, like #1F3361.',
          style: _hexIsValid
              ? AppText.captionMuted
              : AppText.caption.copyWith(color: AppColors.error),
        ),
        gap(16),
        WfCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lighting off? Drag to make it darker or lighter', style: AppText.captionMuted),
              Slider(
                value: _lightness.clamp(0.05, 0.95),
                min: 0.05,
                max: 0.95,
                onChanged: _onSlide,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
