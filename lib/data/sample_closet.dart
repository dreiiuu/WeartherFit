// WeartherFit – sample closet (2 sweaters, 5 polos, 3 shirts,
// 5 pants, 2 shorts, 1 jogger) so screens have something to show.
// Replace with your real clothes once the database is in.
import 'package:material_ui/material_ui.dart';

import '../models/clothing_item.dart';

/// Monk Skin Tone scale, shades 1–10 (same swatches as the Figma screen).
const skinTones = [
  Color(0xFFF6EDE4), Color(0xFFF3E7DB), Color(0xFFF7EAD0), Color(0xFFEADABA),
  Color(0xFFD7BD96), Color(0xFFA07E56), Color(0xFF825C43), Color(0xFF604134),
  Color(0xFF3A312A), Color(0xFF292420),
];

List<ClothingItem> sampleCloset() {
  var n = 0;
  ClothingItem item(String name, ItemCategory c, String type, int hex, String colorName,
          String fabric, String fit) =>
      ClothingItem(
        id: 'sample_${n++}',
        name: name,
        category: c,
        type: type,
        color: Color(hex),
        colorName: colorName,
        fabric: fabric,
        fit: fit,
      );

  return [
    // Tops – polos
    item('Navy polo', ItemCategory.top, 'Polo', 0xFF1F3361, 'Navy', 'Cotton', 'Regular'),
    item('Olive polo', ItemCategory.top, 'Polo', 0xFF6B7345, 'Olive', 'Cotton', 'Regular'),
    item('Beige polo', ItemCategory.top, 'Polo', 0xFFD4C2A3, 'Beige', 'Linen', 'Regular'),
    item('Maroon polo', ItemCategory.top, 'Polo', 0xFF73212B, 'Maroon', 'Cotton', 'Slim'),
    item('Light blue polo', ItemCategory.top, 'Polo', 0xFFA9C4E0, 'Light blue', 'Cotton', 'Regular'),
    // Tops – shirts
    item('White shirt', ItemCategory.top, 'Shirt', 0xFFF7F5F0, 'White', 'Cotton', 'Loose'),
    item('Black shirt', ItemCategory.top, 'Shirt', 0xFF1F1F1F, 'Black', 'Blend', 'Regular'),
    item('Gray tee', ItemCategory.top, 'T-shirt', 0xFF9A9A9A, 'Gray', 'Cotton', 'Regular'),
    // Layers – sweaters
    item('Gray sweater', ItemCategory.layer, 'Sweater', 0xFF8C8C8C, 'Gray', 'Knit', 'Regular'),
    item('Cream sweater', ItemCategory.layer, 'Sweater', 0xFFEDE3D1, 'Cream', 'Knit', 'Loose'),
    // Bottoms – pants
    item('Khaki chinos', ItemCategory.bottom, 'Pants', 0xFFC2A878, 'Khaki', 'Cotton', 'Regular'),
    item('Dark jeans', ItemCategory.bottom, 'Pants', 0xFF2B3A55, 'Indigo', 'Denim', 'Slim'),
    item('Black slacks', ItemCategory.bottom, 'Pants', 0xFF222222, 'Black', 'Blend', 'Regular'),
    item('Light jeans', ItemCategory.bottom, 'Pants', 0xFF8FA6C4, 'Light blue', 'Denim', 'Regular'),
    item('Olive cargo pants', ItemCategory.bottom, 'Pants', 0xFF5C6340, 'Olive', 'Cotton', 'Loose'),
    // Bottoms – shorts + jogger
    item('Khaki shorts', ItemCategory.bottom, 'Shorts', 0xFFCCB58C, 'Khaki', 'Cotton', 'Regular'),
    item('Navy shorts', ItemCategory.bottom, 'Shorts', 0xFF22345A, 'Navy', 'Polyester / Dri-fit', 'Loose'),
    item('Gray joggers', ItemCategory.bottom, 'Joggers', 0xFF7A7A7A, 'Gray', 'Blend', 'Loose'),
  ];
}
