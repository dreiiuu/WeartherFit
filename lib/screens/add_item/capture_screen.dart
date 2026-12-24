// Add item – Capture (camera UI).
// The real camera + background removal come in the camera step.
// For now the shutter uses a demo photo so the whole flow can be tried.
import 'package:material_ui/material_ui.dart';

import '../../models/clothing_item.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/garment.dart';
import 'confirm_colors_screen.dart';

class CaptureScreen extends StatelessWidget {
  const CaptureScreen({super.key});

  ClothingItem _demoItem() => ClothingItem(
        id: 'item_${DateTime.now().millisecondsSinceEpoch}',
        name: 'New polo',
        category: ItemCategory.top,
        type: 'Polo',
        color: const Color(0xFF1F3361),
        colorName: 'Navy',
        fabric: 'Cotton',
        fit: 'Regular',
      );

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    final demo = _demoItem();
    void shoot() => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ConfirmColorsScreen(draft: demo)),
        );

    return Scaffold(
      backgroundColor: const Color(0xFF141414),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, 8, Space.screen, 32),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text('Add item',
                        textAlign: TextAlign.center, style: AppText.subtitle.copyWith(color: white)),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              gap(12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, size: 16, color: white),
                    hgap(8),
                    Text('Lay it flat on a plain surface, good light',
                        style: AppText.caption.copyWith(color: white)),
                  ],
                ),
              ),
              gap(20),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8C8070),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: white.withValues(alpha: 0.8), width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Garment(item: demo, size: 200),
                ),
              ),
              gap(12),
              Text('Camera coming soon: the shutter uses a demo photo.',
                  style: AppText.caption.copyWith(color: white.withValues(alpha: 0.6))),
              gap(20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.photo_library_outlined, color: white, size: 22),
                  ),
                  GestureDetector(
                    onTap: shoot,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: white,
                        shape: BoxShape.circle,
                        border: Border.all(color: white.withValues(alpha: 0.4), width: 6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48, height: 48),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
