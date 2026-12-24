// WeartherFit – data models.
import 'package:material_ui/material_ui.dart';

enum ItemCategory { top, bottom, layer }

extension ItemCategoryLabel on ItemCategory {
  String get label => switch (this) {
        ItemCategory.top => 'Top',
        ItemCategory.bottom => 'Bottom',
        ItemCategory.layer => 'Layer',
      };
}

/// Choices shown on the Tag Details screen.
const typesByCategory = {
  ItemCategory.top: ['Polo', 'Shirt', 'T-shirt', 'Dri-fit'],
  ItemCategory.bottom: ['Pants', 'Shorts', 'Joggers'],
  ItemCategory.layer: ['Sweater', 'Hoodie', 'Jacket'],
};
const fabrics = ['Cotton', 'Linen', 'Polyester / Dri-fit', 'Denim', 'Knit', 'Blend'];
const fits = ['Slim', 'Regular', 'Loose'];

class ClothingItem {
  final String id;
  String name;
  ItemCategory category;
  String type;
  Color color;
  String colorName;
  String fabric;
  String fit;
  DateTime? lastWorn;
  int timesWorn;
  bool neverSuggest;

  ClothingItem({
    required this.id,
    required this.name,
    required this.category,
    required this.type,
    required this.color,
    required this.colorName,
    required this.fabric,
    required this.fit,
    this.lastWorn,
    this.timesWorn = 0,
    this.neverSuggest = false,
  });

  bool get isLight => color.computeLuminance() > 0.45;
}

/// One 👍/👎 answer. Saved now, used by the learning step later.
class FeedbackEntry {
  final String topId;
  final String bottomId;
  final bool liked;
  final Set<String> reasons;
  final double? feelsLike;
  final DateTime date;

  FeedbackEntry({
    required this.topId,
    required this.bottomId,
    required this.liked,
    this.reasons = const {},
    this.feelsLike,
    DateTime? date,
  }) : date = date ?? DateTime.now();
}
