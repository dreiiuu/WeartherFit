// WeartherFit – the outfit picker and what it learns from 👍/👎.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:weartherfit/data/sample_closet.dart';
import 'package:weartherfit/logic/outfit_picker.dart';
import 'package:weartherfit/models/clothing_item.dart';
import 'package:weartherfit/services/weather_service.dart';

final now = DateTime(2026, 12, 24, 9);

WeatherSnapshot weather(double feelsLike, {int rain = 10}) => WeatherSnapshot(
      temperature: feelsLike - 3,
      feelsLike: feelsLike,
      humidity: 70,
      feelsLikeMax: feelsLike + 1,
      rainChanceMax: rain,
      uvMax: 6,
      weatherCode: 1,
      fetchedAt: now,
    );

List<Outfit> pick(
  List<ClothingItem> closet, {
  double feelsLike = 37,
  int rain = 10,
  WearSetting setting = WearSetting.outdoors,
  Set<String> comfort = const {},
  List<FeedbackEntry> feedback = const [],
  int count = 3,
}) =>
    pickOutfits(
      closet: closet,
      weather: weather(feelsLike, rain: rain),
      setting: setting,
      comfort: comfort,
      undertone: 'Warm',
      feedback: feedback,
      count: count,
      now: now,
    );

FeedbackEntry reject(Outfit o, Set<String> reasons, {int daysAgo = 1, double feelsLike = 37}) =>
    FeedbackEntry(
      topId: o.top.id,
      bottomId: o.bottom.id,
      liked: false,
      reasons: reasons,
      feelsLike: feelsLike,
      date: now.subtract(Duration(days: daysAgo)),
    );

bool samePair(Outfit a, Outfit b) => a.top.id == b.top.id && a.bottom.id == b.bottom.id;

void main() {
  test('hot day: shorts first, and no denim', () {
    final best = pick(sampleCloset()).first;
    expect(best.bottom.type, 'Shorts');
    expect(best.bottom.fabric == 'Denim', isFalse);
  });

  test('cool day: long bottoms and a layer to wear', () {
    final best = pick(sampleCloset(), feelsLike: 19).first;
    expect(best.bottom.type == 'Shorts', isFalse);
    expect(best.layerNote!.contains('on top'), isTrue);
  });

  test('rain: denim is not the first choice', () {
    final best = pick(sampleCloset(), feelsLike: 27, rain: 90).first;
    expect(best.bottom.fabric == 'Denim', isFalse);
  });

  test('clothes worn yesterday move down', () {
    final closet = sampleCloset();
    final first = pick(closet).first;
    first.top.lastWorn = now.subtract(const Duration(days: 1));
    expect(pick(closet).first.top.id == first.top.id, isFalse);
  });

  test('a pair rejected today never comes back today', () {
    final closet = sampleCloset();
    final feedback = <FeedbackEntry>[];
    final shown = <Outfit>[];
    for (var i = 0; i < 5; i++) {
      final o = pick(closet, feedback: feedback).first;
      expect(shown.any((s) => samePair(s, o)), isFalse);
      shown.add(o);
      feedback.add(reject(o, {}, daysAgo: 0));
    }
  });

  test('"Too hot" lowers those clothes on hot days, not on cool days', () {
    final closet = sampleCloset();
    final o = pick(closet).first;
    final feedback = [reject(o, {'Too hot'}, feelsLike: 37)];
    double scoreAt(double feels, List<FeedbackEntry> f) =>
        pick(closet, feelsLike: feels, feedback: f, count: 99)
            .firstWhere((x) => x.top.id == o.top.id)
            .score;
    final dropHot = scoreAt(37, []) - scoreAt(37, feedback);
    final dropCool = scoreAt(24, []) - scoreAt(24, feedback);
    expect(dropHot > 0.05, isTrue);
    expect(dropCool < dropHot, isTrue);
  });

  test('old answers fade', () {
    final closet = sampleCloset();
    final o = pick(closet).first;
    double scoreAfter(int daysAgo) =>
        pick(closet, feedback: [reject(o, {'Itchy fabric'}, daysAgo: daysAgo)], count: 99)
            .firstWhere((x) => x.top.id == o.top.id)
            .score;
    expect(scoreAfter(180) > scoreAfter(1), isTrue);
  });

  test('colors: neutrals are safe, two loud clashing colors are not', () {
    const white = Color(0xFFF7F5F0), navy = Color(0xFF1F3361);
    const red = Color(0xFFE02020), purple = Color(0xFF9C27B0);
    expect(harmonyOf(white, navy) > 0.9, isTrue);
    expect(harmonyOf(red, purple) < 0.6, isTrue);
  });

  test('only claims to suit the undertone when the color really does', () {
    for (final o in pick(sampleCloset(), count: 99)) {
      if (o.colorNote.contains('undertone')) {
        expect(skinFit(o.top.color, 'Warm', null) >= 0.95, isTrue);
      }
    }
  });
}
