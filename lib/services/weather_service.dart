// WeartherFit – weather service (Open-Meteo, free, no API key needed).
//
// What this file does:
//   1. Gets today's weather for a location (feels-like, humidity, rain, UV).
//   2. Saves the last result on the phone and falls back to it when offline
//      (this powers the "Today – Offline" screen).
//   3. Turns Open-Meteo's weather code into a label + icon name.
//   4. Searches cities by name (for the "Type my city" screen).
//
// Weather data by Open-Meteo.com (CC BY 4.0) – show this credit in Profile.
//
// pubspec.yaml (already added via `flutter pub add`):
//   http, shared_preferences

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Heat levels
// ---------------------------------------------------------------------------

/// Uses the same bands as PAGASA's heat index advisories.
/// Note: Open-Meteo's "apparent temperature" is a feels-like value. It is
/// close to, but not the same as, PAGASA's official heat index, so the UI
/// should say "Feels like", never "Heat index".
enum HeatLevel { comfortable, caution, extremeCaution, danger, extremeDanger }

HeatLevel heatLevelFor(double feelsLike) {
  if (feelsLike >= 52) return HeatLevel.extremeDanger;
  if (feelsLike >= 42) return HeatLevel.danger;
  if (feelsLike >= 33) return HeatLevel.extremeCaution;
  if (feelsLike >= 27) return HeatLevel.caution;
  return HeatLevel.comfortable;
}

String heatLabel(HeatLevel level) => switch (level) {
      HeatLevel.comfortable => 'Comfortable',
      HeatLevel.caution => 'Warm',
      HeatLevel.extremeCaution => 'Very hot',
      HeatLevel.danger => 'Dangerous heat',
      HeatLevel.extremeDanger => 'Extreme heat',
    };

// ---------------------------------------------------------------------------
// Weather condition (from WMO weather codes)
// ---------------------------------------------------------------------------

class WeatherCondition {
  final String label; // e.g. "Light rain"
  final String icon; // icon name to map in the UI: sun, cloud-sun, cloud, fog, rain, storm
  const WeatherCondition(this.label, this.icon);
}

WeatherCondition conditionFor(int code) {
  if (code == 0) return const WeatherCondition('Clear sky', 'sun');
  if (code <= 2) return const WeatherCondition('Partly cloudy', 'cloud-sun');
  if (code == 3) return const WeatherCondition('Cloudy', 'cloud');
  if (code == 45 || code == 48) return const WeatherCondition('Foggy', 'fog');
  if (code >= 51 && code <= 57) return const WeatherCondition('Drizzle', 'rain');
  if (code >= 61 && code <= 65) return const WeatherCondition('Rain', 'rain');
  if (code >= 80 && code <= 82) return const WeatherCondition('Rain showers', 'rain');
  if (code >= 95) return const WeatherCondition('Thunderstorm', 'storm');
  return const WeatherCondition('Mixed weather', 'cloud');
}

// ---------------------------------------------------------------------------
// Weather snapshot
// ---------------------------------------------------------------------------

class WeatherSnapshot {
  final double temperature; // actual °C right now
  final double feelsLike; // apparent °C right now
  final double humidity; // %
  final double feelsLikeMax; // today's peak feels-like °C
  final int rainChanceMax; // today's highest rain chance %
  final double uvMax; // today's highest UV index
  final int weatherCode; // WMO code
  final DateTime fetchedAt;
  final bool fromCache; // true = offline / saved data

  const WeatherSnapshot({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.feelsLikeMax,
    required this.rainChanceMax,
    required this.uvMax,
    required this.weatherCode,
    required this.fetchedAt,
    this.fromCache = false,
  });

  HeatLevel get heatLevel => heatLevelFor(feelsLike);
  HeatLevel get peakHeatLevel => heatLevelFor(feelsLikeMax);
  WeatherCondition get condition => conditionFor(weatherCode);
  bool get likelyRain => rainChanceMax >= 50;
  bool get strongSun => uvMax >= 8;

  /// For the offline badge: "Last updated 3h ago".
  String get lastUpdatedLabel {
    final diff = DateTime.now().difference(fetchedAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return 'Last updated ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Last updated ${diff.inHours}h ago';
    return 'Last updated ${diff.inDays}d ago';
  }

  factory WeatherSnapshot.fromApi(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;
    double firstDaily(String key) => ((daily[key] as List).first as num).toDouble();

    return WeatherSnapshot(
      temperature: (current['temperature_2m'] as num).toDouble(),
      feelsLike: (current['apparent_temperature'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      feelsLikeMax: firstDaily('apparent_temperature_max'),
      rainChanceMax: firstDaily('precipitation_probability_max').round(),
      uvMax: firstDaily('uv_index_max'),
      fetchedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'temperature': temperature,
        'feelsLike': feelsLike,
        'humidity': humidity,
        'feelsLikeMax': feelsLikeMax,
        'rainChanceMax': rainChanceMax,
        'uvMax': uvMax,
        'weatherCode': weatherCode,
        'fetchedAt': fetchedAt.toIso8601String(),
      };

  factory WeatherSnapshot.fromJson(Map<String, dynamic> j, {bool fromCache = false}) =>
      WeatherSnapshot(
        temperature: (j['temperature'] as num).toDouble(),
        feelsLike: (j['feelsLike'] as num).toDouble(),
        humidity: (j['humidity'] as num).toDouble(),
        feelsLikeMax: (j['feelsLikeMax'] as num).toDouble(),
        rainChanceMax: (j['rainChanceMax'] as num).toInt(),
        uvMax: (j['uvMax'] as num).toDouble(),
        weatherCode: (j['weatherCode'] as num).toInt(),
        fetchedAt: DateTime.parse(j['fetchedAt'] as String),
        fromCache: fromCache,
      );
}

// ---------------------------------------------------------------------------
// City search result (for "Type my city")
// ---------------------------------------------------------------------------

class CityResult {
  final String name; // "Quezon City"
  final String region; // "Metro Manila, Philippines"
  final double lat;
  final double lon;
  const CityResult(this.name, this.region, this.lat, this.lon);

  Map<String, dynamic> toJson() => {'name': name, 'region': region, 'lat': lat, 'lon': lon};
  factory CityResult.fromJson(Map<String, dynamic> j) => CityResult(
        j['name'] as String,
        j['region'] as String,
        (j['lat'] as num).toDouble(),
        (j['lon'] as num).toDouble(),
      );
}

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

class WeatherService {
  static const _cacheKey = 'weartherfit_weather_cache_v1';
  static const _cityKey = 'weartherfit_home_city_v1';

  /// Re-use a result younger than this instead of calling the API again.
  /// Keeps the app far below Open-Meteo's free limit (< 10,000 calls/day).
  static const _freshFor = Duration(minutes: 30);

  final http.Client _client;
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  /// Today's weather. Falls back to the saved copy when offline.
  Future<WeatherSnapshot> getToday({
    required double lat,
    required double lon,
    bool forceRefresh = false,
  }) async {
    final cached = await _loadWeatherCache();
    if (!forceRefresh &&
        cached != null &&
        DateTime.now().difference(cached.fetchedAt) < _freshFor) {
      return cached;
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toStringAsFixed(3),
      'longitude': lon.toStringAsFixed(3),
      'current': 'temperature_2m,apparent_temperature,relative_humidity_2m,weather_code',
      'daily': 'apparent_temperature_max,precipitation_probability_max,uv_index_max',
      'timezone': 'auto',
      'forecast_days': '1',
    });

    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) {
        throw WeatherException('Open-Meteo returned ${res.statusCode}');
      }
      final snap = WeatherSnapshot.fromApi(jsonDecode(res.body) as Map<String, dynamic>);
      await _saveWeatherCache(snap);
      return snap;
    } catch (e) {
      if (cached != null) return cached; // already marked fromCache
      throw WeatherException('No weather available yet: $e');
    }
  }

  /// City search for the "Type my city" screen. Biased to the Philippines.
  Future<List<CityResult>> searchCity(String query) async {
    if (query.trim().length < 2) return [];
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query.trim(),
      'count': '8',
      'language': 'en',
      'format': 'json',
      'countryCode': 'PH',
    });
    final res = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw WeatherException('City search failed (${res.statusCode})');
    }
    final results = (jsonDecode(res.body) as Map<String, dynamic>)['results'] as List? ?? [];
    return results.map((r) {
      final m = r as Map<String, dynamic>;
      final region = [m['admin1'], m['country']].whereType<String>().join(', ');
      return CityResult(
        m['name'] as String,
        region,
        (m['latitude'] as num).toDouble(),
        (m['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  /// Save / load the user's home city (from GPS or "Type my city").
  Future<void> saveHomeCity(CityResult city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, jsonEncode(city.toJson()));
  }

  Future<CityResult?> loadHomeCity() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cityKey);
    if (raw == null) return null;
    return CityResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> _saveWeatherCache(WeatherSnapshot s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(s.toJson()));
  }

  Future<WeatherSnapshot?> _loadWeatherCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null) return null;
    return WeatherSnapshot.fromJson(jsonDecode(raw) as Map<String, dynamic>, fromCache: true);
  }
}

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);
  @override
  String toString() => 'WeatherException: $message';
}
