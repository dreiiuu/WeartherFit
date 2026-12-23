// WeartherFit – unit tests (no phone or internet needed). Run: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:weartherfit/data/sample_closet.dart';
import 'package:weartherfit/logic/outfit_picker.dart';
import 'package:weartherfit/services/daily_notice.dart';
import 'package:weartherfit/services/weather_service.dart';

WeatherSnapshot weather({double feelsLike = 38, int rain = 70, double uv = 11}) => WeatherSnapshot(
      temperature: 32,
      feelsLike: feelsLike,
      humidity: 78,
      feelsLikeMax: feelsLike + 1,
      rainChanceMax: rain,
      uvMax: uv,
      weatherCode: 61,
      fetchedAt: DateTime.now(),
    );

void main() {
  test('heat levels follow PAGASA bands', () {
    expect(heatLevelFor(25), HeatLevel.comfortable);
    expect(heatLevelFor(30), HeatLevel.caution);
    expect(heatLevelFor(38), HeatLevel.extremeCaution);
    expect(heatLevelFor(45), HeatLevel.danger);
    expect(heatLevelFor(55), HeatLevel.extremeDanger);
  });

  test('notice mentions umbrella and UV when needed', () {
    final text = buildNoticeText(weather());
    expect(text, contains('umbrella'));
    expect(text, contains('UV 11'));
    expect(text, contains('WeartherFit'));
  });

  test('hot day: picks avoid sweaters and favor breathable tops', () {
    final outfits = pickOutfits(
      closet: sampleCloset(),
      weather: weather(),
      setting: WearSetting.outdoors,
      comfort: {},
      undertone: 'Warm',
    );
    expect(outfits, isNotEmpty);
    for (final o in outfits) {
      expect(o.top.type, isNot('Sweater'));
    }
    expect(breathability(outfits.first.top.fabric), greaterThanOrEqualTo(0.75));
  });

  test('"I avoid shorts" keeps shorts out of the top pick', () {
    final outfits = pickOutfits(
      closet: sampleCloset(),
      weather: weather(),
      setting: WearSetting.outdoors,
      comfort: {'I avoid shorts'},
      undertone: 'Warm',
    );
    expect(outfits.first.bottom.type, isNot('Shorts'));
  });

  test('air-con setting suggests bringing a layer', () {
    final outfits = pickOutfits(
      closet: sampleCloset(),
      weather: weather(),
      setting: WearSetting.aircon,
      comfort: {},
      undertone: 'Warm',
    );
    expect(outfits.first.layer, isNotNull);
  });

  test('no bottoms → no outfits (shows "Add a bottom")', () {
    final tops = sampleCloset().where((i) => i.type != 'Pants' && i.type != 'Shorts' && i.type != 'Joggers').toList();
    final outfits = pickOutfits(
      closet: tops,
      weather: weather(),
      setting: WearSetting.commute,
      comfort: {},
      undertone: 'Warm',
    );
    expect(outfits, isEmpty);
  });
}
