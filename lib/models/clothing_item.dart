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
  ItemCategory.top: ['Polo', 'Shirt', 'T-shirt', 'Long sleeve', 'Dri-fit'],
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

  /// Name of the saved photo, or null to show the drawing instead.
  String? photo;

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
    this.photo,
  });

  bool get isLight => color.computeLuminance() > 0.45;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'type': type,
        'color': color.toARGB32(),
        'colorName': colorName,
        'fabric': fabric,
        'fit': fit,
        'lastWorn': lastWorn?.toIso8601String(),
        'timesWorn': timesWorn,
        'neverSuggest': neverSuggest,
        'photo': photo,
      };

  factory ClothingItem.fromJson(Map<String, dynamic> j) => ClothingItem(
        id: j['id'] as String,
        name: j['name'] as String,
        category: ItemCategory.values.byName(j['category'] as String),
        type: j['type'] as String,
        color: Color(j['color'] as int),
        colorName: j['colorName'] as String,
        fabric: j['fabric'] as String,
        fit: j['fit'] as String,
        lastWorn: j['lastWorn'] == null ? null : DateTime.parse(j['lastWorn'] as String),
        timesWorn: j['timesWorn'] as int? ?? 0,
        neverSuggest: j['neverSuggest'] as bool? ?? false,
        photo: j['photo'] as String?,
      );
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

  Map<String, dynamic> toJson() => {
        'topId': topId,
        'bottomId': bottomId,
        'liked': liked,
        'reasons': reasons.toList(),
        'feelsLike': feelsLike,
        'date': date.toIso8601String(),
      };

  factory FeedbackEntry.fromJson(Map<String, dynamic> j) => FeedbackEntry(
        topId: j['topId'] as String,
        bottomId: j['bottomId'] as String,
        liked: j['liked'] as bool,
        reasons: {for (final r in j['reasons'] as List? ?? const []) r as String},
        feelsLike: (j['feelsLike'] as num?)?.toDouble(),
        date: DateTime.parse(j['date'] as String),
      );
}
