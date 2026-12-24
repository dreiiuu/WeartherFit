// WeartherFit – clothing illustration (same shapes as the Figma mockups).
// Shown for items that have no photo.
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/clothing_item.dart';
import '../services/photo_store.dart';
import '../theme/app_colors.dart';

const _shirt =
    '<path d="M20.38 3.46 16 2a4 4 0 0 1-8 0L3.62 3.46a2 2 0 0 0-1.34 2.23l.58 3.47a1 1 0 0 0 .99.84H6v10c0 1.1.9 2 2 2h8a2 2 0 0 0 2-2V10h2.15a1 1 0 0 0 .99-.84l.58-3.47a2 2 0 0 0-1.34-2.23z"/>';
const _shorts = '<path d="M5 3h14l1.5 15h-6.5l-2-7-2 7H3.5z"/>';
const _pants = '<path d="M6 2h12l1.2 20h-5.4L12 10l-1.8 12H4.8z"/>';
const _sweater =
    '<path d="M8 2.5 4.5 4.2a2 2 0 0 0-1.1 1.6L2 20h3.4l1.6-9.5V21h10v-10.5L18.6 20H22L20.6 5.8a2 2 0 0 0-1.1-1.6L16 2.5a4 4 0 0 1-8 0Z"/>';

String _pathFor(ClothingItem item) => switch (item.type) {
      'Shorts' => _shorts,
      'Pants' || 'Joggers' => _pants,
      'Sweater' || 'Hoodie' || 'Jacket' => _sweater,
      _ => _shirt,
    };

class Garment extends StatelessWidget {
  final ClothingItem item;
  final double size;
  const Garment({super.key, required this.item, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final stroke = Color.lerp(item.color, Colors.black, 0.35)!;
    final svg = '<svg width="24" height="24" viewBox="0 0 24 24" '
        'fill="${hexOf(item.color)}" stroke="${hexOf(stroke)}" stroke-width="1" '
        'stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">${_pathFor(item)}</svg>';
    return SvgPicture.string(svg, width: size, height: size);
  }
}

/// Photo well: the item's own photo, or the drawing if it has none.
class GarmentPhoto extends StatefulWidget {
  final ClothingItem item;
  final double height;
  final double garmentSize;

  /// A new photo that isn't saved yet (add-item screens).
  final Uint8List? unsavedPhoto;
  const GarmentPhoto({
    super.key,
    required this.item,
    this.height = 96,
    this.garmentSize = 64,
    this.unsavedPhoto,
  });

  @override
  State<GarmentPhoto> createState() => _GarmentPhotoState();
}

class _GarmentPhotoState extends State<GarmentPhoto> {
  Uint8List? _saved;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(GarmentPhoto old) {
    super.didUpdateWidget(old);
    _load();
  }

  Future<void> _load() async {
    final name = widget.item.photo;
    _saved = name == null ? null : PhotoStore.cached(name);
    if (name == null || _saved != null) return;
    try {
      final bytes = await PhotoStore.load(name);
      // The tile may be showing another item by now.
      if (mounted && widget.item.photo == name) setState(() => _saved = bytes);
    } catch (_) {
      // Keep the drawing if the photo can't be read.
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.unsavedPhoto ?? _saved;
    final drawing = Garment(item: widget.item, size: widget.garmentSize);
    return Container(
      height: widget.height,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: photo == null
          ? drawing
          : Image.memory(
              photo,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => drawing,
            ),
    );
  }
}
