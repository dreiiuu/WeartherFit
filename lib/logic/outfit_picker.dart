// WeartherFit – SIMPLE outfit picker (placeholder).
// Good enough to drive the Today screen now. The full recommendation engine
// (color harmony, skin-tone fit, learning from 👍/👎) replaces this later,
// keeping the same pickOutfits() signature so the screen doesn't change.
import '../models/clothing_item.dart';
import '../services/weather_service.dart';

enum WearSetting { outdoors, commute, aircon }

extension WearSettingLabel on WearSetting {
  String get label => switch (this) {
        WearSetting.outdoors => 'Outdoors',
        WearSetting.commute => 'Commute',
        WearSetting.aircon => 'Air-con',
      };
}

class Outfit {
  final ClothingItem top;
  final ClothingItem bottom;
  final ClothingItem? layer; // "bring this" for air-con
  final List<String> why;
  const Outfit({required this.top, required this.bottom, this.layer, required this.why});
}

const _neutrals = {'White', 'Black', 'Gray', 'Beige', 'Cream', 'Navy', 'Khaki', 'Indigo'};

double breathability(String fabric) => switch (fabric) {
      'Linen' => 1.0,
      'Cotton' => 0.8,
      'Polyester / Dri-fit' => 0.75,
      'Blend' => 0.6,
      'Denim' => 0.4,
      'Knit' => 0.2,
      _ => 0.5,
    };

List<Outfit> pickOutfits({
  required List<ClothingItem> closet,
  required WeatherSnapshot? weather,
  required WearSetting setting,
  required Set<String> comfort,
  required String undertone,
  bool leastWornFirst = false,
  int count = 3,
}) {
  final feels = weather?.feelsLike ?? 30;
  final hot = feels >= 32;
  final avoidShorts = comfort.contains('I avoid shorts');
  final getsCold = comfort.contains('I get cold in air-con');

  final tops = closet.where((i) => i.category == ItemCategory.top && !i.neverSuggest).toList();
  final bottoms = closet.where((i) => i.category == ItemCategory.bottom && !i.neverSuggest).toList();
  final layers = closet.where((i) => i.category == ItemCategory.layer && !i.neverSuggest).toList();
  if (tops.isEmpty || bottoms.isEmpty) return [];

  double recentPenalty(ClothingItem i) {
    final w = i.lastWorn;
    if (w == null) return 0;
    final days = DateTime.now().difference(w).inDays;
    return days < 3 ? 1.5 : 0;
  }

  double score(ClothingItem t, ClothingItem b) {
    var s = 0.0;
    if (hot) {
      s += 2 * (breathability(t.fabric) + breathability(b.fabric));
      if (t.isLight) s += 1;
      if (b.type == 'Shorts') s += avoidShorts ? -4 : 1.5;
      if (b.fabric == 'Denim') s -= 0.5;
    } else {
      if (b.type == 'Pants') s += 1;
    }
    if (_neutrals.contains(t.colorName) || _neutrals.contains(b.colorName)) s += 0.8;
    if (t.colorName == b.colorName) s -= 0.6; // same color top+bottom looks flat
    s -= recentPenalty(t) + recentPenalty(b);
    if (leastWornFirst) s -= 0.4 * (t.timesWorn + b.timesWorn);
    return s;
  }

  final combos = <(ClothingItem, ClothingItem, double)>[];
  for (final t in tops) {
    for (final b in bottoms) {
      combos.add((t, b, score(t, b)));
    }
  }
  combos.sort((a, b) => b.$3.compareTo(a.$3));

  // Avoid repeating the same top in the top picks.
  final usedTops = <String>{};
  final result = <Outfit>[];
  final wantLayer = setting == WearSetting.aircon || (setting == WearSetting.commute && getsCold);
  final layer = wantLayer && layers.isNotEmpty ? layers.first : null;

  for (final (t, b, _) in combos) {
    if (usedTops.contains(t.id)) continue;
    usedTops.add(t.id);

    final why = <String>[];
    if (hot && breathability(t.fabric) >= 0.75) why.add('Breathable ${t.fabric.toLowerCase()}');
    if (hot && t.isLight) why.add('Light colors stay cooler');
    if (hot && b.type == 'Shorts') why.add('Shorts for the heat');
    if (_neutrals.contains(t.colorName) || _neutrals.contains(b.colorName)) {
      why.add('Neutrals suit ${undertone.toLowerCase()} undertones');
    }
    if (why.isEmpty) why.add('Balanced pair');

    result.add(Outfit(top: t, bottom: b, layer: layer, why: why.take(3).toList()));
    if (result.length == count) break;
  }
  return result;
}
