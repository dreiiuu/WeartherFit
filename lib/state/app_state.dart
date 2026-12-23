// WeartherFit – app-wide state.
// Profile settings are saved on the phone (shared_preferences).
// The closet stays in memory for now; the Drift database replaces this later.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/sample_closet.dart';
import '../models/clothing_item.dart';
import '../services/weather_service.dart';

const comfortGroups = {
  'Heat & cold': ['I sweat easily', 'I get cold in air-con', 'I like layering'],
  'Fit': ['I prefer loose fits', 'I like slim fits', 'I avoid shorts'],
  'Colors': ['I avoid bright colors', 'I love bold colors'],
};

const defaultCity = CityResult('Quezon City', 'Metro Manila, Philippines', 14.676, 121.044);

class AppState extends ChangeNotifier {
  int skinTone = 6; // 1–10
  String undertone = 'Warm'; // Warm, Cool, Neutral
  final Set<String> comfort = {'I sweat easily', 'I get cold in air-con'};
  CityResult city = defaultCity;
  bool noticeOn = false;
  bool onboarded = false;

  final List<ClothingItem> closet = sampleCloset();
  final List<FeedbackEntry> feedback = [];

  /// Change something and save.
  void update(VoidCallback change) {
    change();
    notifyListeners();
    save();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    skinTone = p.getInt('wf_skin_tone') ?? skinTone;
    undertone = p.getString('wf_undertone') ?? undertone;
    final c = p.getStringList('wf_comfort');
    if (c != null) {
      comfort
        ..clear()
        ..addAll(c);
    }
    noticeOn = p.getBool('wf_notice_on') ?? false;
    onboarded = p.getBool('wf_onboarded') ?? false;
    city = await WeatherService().loadHomeCity() ?? defaultCity;
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('wf_skin_tone', skinTone);
    await p.setString('wf_undertone', undertone);
    await p.setStringList('wf_comfort', comfort.toList());
    await p.setBool('wf_notice_on', noticeOn);
    await p.setBool('wf_onboarded', onboarded);
    await WeatherService().saveHomeCity(city);
  }

  /// "Delete everything" in Profile.
  Future<void> resetAll() async {
    closet.clear();
    feedback.clear();
    skinTone = 6;
    undertone = 'Warm';
    comfort.clear();
    city = defaultCity;
    noticeOn = false;
    onboarded = false;
    final p = await SharedPreferences.getInstance();
    await p.clear();
    notifyListeners();
  }
}

/// The one shared instance.
final appState = AppState();
