// Add item – Capture. The shutter opens the phone's camera, the small button
// opens the gallery. In Chrome both simply let you choose a photo file.
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../logic/color_detector.dart';
import '../../logic/color_tools.dart';
import '../../logic/type_guess.dart';
import '../../models/clothing_item.dart';
import '../../services/type_detector.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import 'confirm_colors_screen.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  bool _busy = false;

  Future<void> _addPhoto(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Shrunk here, so 100 photos take only about 10 MB on the phone.
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (file == null) return; // cancelled
      final bytes = await file.readAsBytes();
      final color = await detectMainColor(bytes);
      final guess = await TypeDetector.detect(bytes);
      if (mounted) _continue(photo: bytes, color: color, guess: guess);
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          source == ImageSource.camera
              ? "Couldn't open the camera. Try choosing a photo instead."
              : "Couldn't open that photo. Try another one.",
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _continue({Uint8List? photo, Color? color, TypeGuess? guess}) {
    final c = color ?? const Color(0xFF9A9A9A);
    final draft = ClothingItem(
      id: 'item_${DateTime.now().millisecondsSinceEpoch}',
      name: 'New item',
      category: guess?.category ?? ItemCategory.top,
      type: guess?.type ?? 'Polo',
      color: c,
      colorName: colorNameFor(c),
      fabric: 'Cotton',
      fit: 'Regular',
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmColorsScreen(
          draft: draft,
          photo: photo,
          colorWasFound: color != null,
          guess: guess,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, 8, Space.screen, 24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close, color: white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text('Add item',
                        textAlign: TextAlign.center,
                        style: AppText.subtitle.copyWith(color: white)),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              gap(20),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: white.withValues(alpha: 0.5), width: 2),
                  ),
                  alignment: Alignment.center,
                  child: _busy
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(color: white),
                            gap(16),
                            Text('Looking at your photo…',
                                style: AppText.label.copyWith(color: white)),
                          ],
                        )
                      : SingleChildScrollView(
                          child: Column(
                            children: [
                              const Icon(Icons.checkroom_outlined, size: 72, color: white),
                              gap(20),
                              for (final tip in const [
                                'Lay it flat on a plain surface',
                                'Use daylight, not a yellow bulb',
                                'Fill the frame with one item',
                              ]) ...[
                                Text(tip,
                                    textAlign: TextAlign.center,
                                    style: AppText.label.copyWith(color: white)),
                                gap(8),
                              ],
                            ],
                          ),
                        ),
                ),
              ),
              gap(16),
              Text(
                kIsWeb
                    ? 'In the browser, both buttons let you choose a photo file.'
                    : 'Tap the button to open your camera',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: white.withValues(alpha: 0.7)),
              ),
              gap(16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Choose from gallery',
                    onPressed: _busy ? null : () => _addPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, color: white, size: 22),
                    style: IconButton.styleFrom(
                      fixedSize: const Size(48, 48),
                      backgroundColor: white.withValues(alpha: 0.14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Take a photo',
                    child: GestureDetector(
                      onTap: () => _addPhoto(ImageSource.camera),
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF8A8A8A), width: 6),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48, height: 48),
                ],
              ),
              gap(8),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: white),
                onPressed: _busy ? null : _continue,
                child: const Text('Add without a photo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
