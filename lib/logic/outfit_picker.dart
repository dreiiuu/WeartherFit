// WeartherFit – the outfit picker.
//
// Scores every top + bottom from 0 to 1 on five things, adds what it learned
// from the user's 👍/👎, and returns the best few:
//   30% weather   – is it the right warmth for the feels-like temperature?
//   25% comfort   – breathable enough, right fit, matches the user's traits
//   20% harmony   – do the two colors work together?
//   10% skin      – does the top flatter the user's undertone and skin tone?
//   15% freshness – not worn in the last few days
import 'dart:math' as math;
import 'dart:ui';

import '../models/clothing_item.dart';
import '../services/weather_service.dart';
import 'color_tools.dart';
import 'taste.dart';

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
  final ClothingItem? layer; // something to bring along
  final String? layerNote;
  final List<String> why; // shown as chips
  final String colorNote; // shown beside the color dots
  final double score;
  const Outfit({
    required this.top,
    required this.bottom,
    this.layer,
    this.layerNote,
    required this.why,
    required this.colorNote,
    required this.score,
  });
}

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
  Color? skin,
  List<FeedbackEntry> feedback = const [],
  bool leastWornFirst = false,
  int count = 3,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final feels = weather?.feelsLike ?? 30;
  // What the clothes have to handle: cool indoors, a bit hotter in the sun.
  final wearTemp = switch (setting) {
    WearSetting.aircon => math.min(feels, 26.0),
    WearSetting.commute => feels,
    WearSetting.outdoors => feels + 1,
  };
  final hot = wearTemp >= 32;
  final rainy = weather?.likelyRain ?? false;

  final usable = closet.where((i) => !i.neverSuggest).toList();
  List<ClothingItem> of(ItemCategory c) => usable.where((i) => i.category == c).toList();
  final tops = of(ItemCategory.top);
  var bottoms = of(ItemCategory.bottom);
  final layers = of(ItemCategory.layer);
  // "I avoid shorts" is a rule, unless shorts are all there is.
  if (comfort.contains('I avoid shorts')) {
    final noShorts = bottoms.where((b) => b.type != 'Shorts').toList();
    if (noShorts.isNotEmpty) bottoms = noShorts;
  }

  final taste = Taste(closet: closet, feedback: feedback, feelsLike: feels, now: today);
  final mostWorn = usable.fold(1, (m, i) => math.max(m, i.timesWorn));

  final scored = <(ClothingItem, ClothingItem, double)>[];
  for (final t in tops) {
    for (final b in bottoms) {
      if (taste.rejectedToday(t, b)) continue;
      var s = 0.30 * _weatherFit(t, b, wearTemp, rainy) +
          0.25 * _comfortFit(t, b, wearTemp, comfort) +
          0.20 * harmonyOf(t.color, b.color) +
          0.10 * skinFit(t.color, undertone, skin) +
          0.15 * math.min(_freshness(t, today), _freshness(b, today)) +
          taste.adjust(t, b);
      if (leastWornFirst) s -= 0.25 * (t.timesWorn + b.timesWorn) / mostWorn;
      scored.add((t, b, s));
    }
  }
  scored.sort((a, b) => b.$3.compareTo(a.$3));

  // Each pick gets a different top, so the choices really differ.
  final usedTops = <String>{};
  final result = <Outfit>[];
  for (final (t, b, s) in scored) {
    if (!usedTops.add(t.id)) continue;
    final (layer, note) = _layerFor(t, layers, setting, feels, comfort);
    result.add(Outfit(
      top: t,
      bottom: b,
      layer: layer,
      layerNote: note,
      why: _why(t, b, hot: hot, rainy: rainy, liked: taste.likedBefore(t, b), today: today),
      colorNote: _colorNote(t, b, undertone, skin),
      score: s,
    ));
    if (result.length == count) break;
  }
  return result;
}

// ---------------------------------------------------------------------------
// The five scores (each 0 to 1)
// ---------------------------------------------------------------------------

/// 0 = coolest to wear, 1 = warmest.
double _warmth(ClothingItem i) {
  var w = 1 - breathability(i.fabric);
  if (i.type == 'Shorts') w -= 0.25;
  if (i.type == 'Long sleeve') w += 0.10;
  if (i.type == 'Pants' || i.type == 'Joggers') w += 0.10;
  if (i.fit == 'Loose') w -= 0.05;
  if (i.fit == 'Slim') w += 0.05;
  return w.clamp(0.0, 1.0);
}

double _weatherFit(ClothingItem t, ClothingItem b, double temp, bool rainy) {
  // Ideal warmth: 0.05 at 36°C and above, rising to 0.65 at 18°C and below.
  final ideal = 0.05 + 0.60 * ((36 - temp) / 18).clamp(0.0, 1.0);
  var fit = 1 - ((_warmth(t) - ideal).abs() + (_warmth(b) - ideal).abs()) / 2 * 1.6;
  if (temp >= 32 && t.isLight) fit += 0.08; // light colors take in less sun
  if (rainy) {
    if (b.fabric == 'Denim') fit -= 0.15; // dries slowly
    if (b.isLight && b.type != 'Shorts') fit -= 0.10; // shows splashes
  }
  return fit.clamp(0.0, 1.0);
}

double _comfortFit(ClothingItem t, ClothingItem b, double temp, Set<String> traits) {
  final airy = (breathability(t.fabric) + breathability(b.fabric)) / 2;
  final sweats = traits.contains('I sweat easily') && temp >= 28;
  var s = sweats ? 0.2 + 0.8 * airy : 0.5 + 0.4 * airy;
  for (final i in [t, b]) {
    if (traits.contains('I prefer loose fits')) {
      if (i.fit == 'Loose') s += 0.10;
      if (i.fit == 'Slim') s -= 0.20;
    }
    if (traits.contains('I like slim fits')) {
      if (i.fit == 'Slim') s += 0.10;
      if (i.fit == 'Loose') s -= 0.10;
    }
    final bright = _strength(i.color) > 45;
    if (bright && traits.contains('I avoid bright colors')) s -= 0.25;
    if (bright && traits.contains('I love bold colors')) s += 0.15;
  }
  return s.clamp(0.0, 1.0);
}

/// How well two clothing colors go together.
double harmonyOf(Color a, Color b) {
  final (la, _, _) = labOf(a);
  final (lb, _, _) = labOf(b);
  final contrast = (la - lb).abs();
  final aNeutral = isNeutral(a), bNeutral = isNeutral(b);

  if (aNeutral && bNeutral) {
    if (contrast >= 25) return 0.95;
    return contrast >= 12 ? 0.75 : 0.5; // nearly the same shade looks flat
  }
  if (aNeutral || bNeutral) return contrast >= 12 ? 1.0 : 0.75;

  var apart = (_hue(a) - _hue(b)).abs();
  if (apart > 180) apart = 360 - apart;
  final loud = _strength(a) > 45 && _strength(b) > 45;
  if (apart <= 30) return contrast >= 15 ? 0.85 : 0.55; // shades of one color
  if (apart >= 150) return loud ? 0.5 : 0.8; // opposites, best if one is muted
  return loud ? 0.25 : 0.55;
}

/// How flattering a top is near the face.
double skinFit(Color top, String undertone, Color? skin) {
  final (light, _, warmth) = labOf(top);
  final isWarm = warmth > 8, isCool = warmth < -6;
  var s = switch (undertone) {
    'Warm' => isWarm ? 1.0 : (isCool ? 0.55 : 0.75),
    'Cool' => isCool ? 1.0 : (isWarm ? 0.55 : 0.75),
    _ => 0.85,
  };
  // Too close to the skin's own lightness looks washed out.
  if (skin != null && (labOf(skin).$1 - light).abs() < 10) s -= 0.25;
  return s;
}

double _freshness(ClothingItem i, DateTime now) {
  final worn = i.lastWorn;
  if (worn == null) return 1;
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(worn.year, worn.month, worn.day))
      .inDays;
  return (days / 5).clamp(0.0, 1.0);
}

// ---------------------------------------------------------------------------
// Color helpers
// ---------------------------------------------------------------------------

const _neutralNames = {'White', 'Black', 'Gray', 'Beige', 'Cream', 'Navy', 'Khaki', 'Indigo'};

bool isNeutral(Color c) => _strength(c) < 12 || _neutralNames.contains(colorNameFor(c));

/// How colorful it is: 0 = gray, above 45 = bright.
double _strength(Color c) {
  final (_, a, b) = labOf(c);
  return math.sqrt(a * a + b * b);
}

double _hue(Color c) {
  final (_, a, b) = labOf(c);
  return math.atan2(b, a) * 180 / math.pi;
}

// ---------------------------------------------------------------------------
// Explanations – only say what is true for this outfit
// ---------------------------------------------------------------------------

List<String> _why(
  ClothingItem t,
  ClothingItem b, {
  required bool hot,
  required bool rainy,
  required bool liked,
  required DateTime today,
}) {
  final fabric = t.fabric == 'Polyester / Dri-fit' ? 'dri-fit' : t.fabric.toLowerCase();
  final why = [
    if (liked) 'You liked this before',
    if (hot && breathability(t.fabric) >= 0.75) 'Breathable $fabric',
    if (hot && t.isLight) 'Light colors stay cooler',
    if (hot && b.type == 'Shorts') 'Shorts for the heat',
    if (rainy && !b.isLight && b.fabric != 'Denim') 'Rain-friendly bottoms',
    if (t.lastWorn != null && b.lastWorn != null && _freshness(t, today) == 1 && _freshness(b, today) == 1)
      'Not worn this week',
  ];
  return why.isEmpty ? ['Good for this weather'] : why.take(3).toList();
}

String _colorNote(ClothingItem t, ClothingItem b, String undertone, Color? skin) {
  if (undertone != 'Neutral' && skinFit(t.color, undertone, skin) >= 0.95) {
    return 'Suits your ${undertone.toLowerCase()} undertone';
  }
  final tNeutral = isNeutral(t.color), bNeutral = isNeutral(b.color);
  if (tNeutral && bNeutral) return 'Easy neutral pair';
  if (tNeutral || bNeutral) return 'Neutral lets the color stand out';
  return harmonyOf(t.color, b.color) >= 0.8 ? 'Colors that work together' : 'A bolder color mix';
}

(ClothingItem?, String?) _layerFor(
  ClothingItem top,
  List<ClothingItem> layers,
  WearSetting setting,
  double feels,
  Set<String> comfort,
) {
  final chilly = feels < 23;
  final forAircon = setting == WearSetting.aircon ||
      (setting == WearSetting.commute && comfort.contains('I get cold in air-con'));
  final likesIt = comfort.contains('I like layering') && feels < 29;
  if (layers.isEmpty || !(chilly || forAircon || likesIt)) return (null, null);

  final best = layers.reduce(
    (a, b) => harmonyOf(b.color, top.color) > harmonyOf(a.color, top.color) ? b : a,
  );
  final name = best.name.toLowerCase();
  final note = chilly
      ? "It's cool out. Wear your $name on top."
      : forAircon
          ? 'Heading somewhere with air-con? Bring your $name.'
          : 'Mild enough to layer your $name.';
  return (best, note);
}
