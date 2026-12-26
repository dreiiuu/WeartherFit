// WeartherFit – daily morning weather notice (Android only).
//
// Runs in the background around the chosen time, fetches the weather, and
// shows one notification. Uses the coordinates saved during onboarding, so it
// does NOT need background location permission.
//
// Written for:
//   flutter_local_notifications 20.x  (named parameters: settings:, id:, ...)
//   workmanager 0.10.x
//
// android/app/src/main/AndroidManifest.xml, inside <manifest>:
//   <uses-permission android:name="android.permission.INTERNET"/>
//   <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
//
// main.dart (later, when we build the app shell):
//   WidgetsFlutterBinding.ensureInitialized();
//   await Workmanager().initialize(callbackDispatcher);

import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'weather_service.dart';

const dailyWeatherTask = 'weartherfit_daily_weather';
const _testTask = 'weartherfit_test_notice';
const _lastRunKey = 'wf_notice_last_run';
const _channelId = 'daily_weather';
const _channelName = 'Daily weather';

// ---------------------------------------------------------------------------
// Notification text (pure function – easy to unit test, no phone needed)
// ---------------------------------------------------------------------------

String buildNoticeTitle(WeatherSnapshot s) =>
    'Today: ${s.temperature.round()}°C, feels ${heatLabel(s.heatLevel).toLowerCase()}';

String buildNoticeText(WeatherSnapshot s) {
  final parts = <String>[
    'Feels like up to ${s.feelsLikeMax.round()}°C.',
  ];
  if (s.likelyRain) {
    parts.add('${s.rainChanceMax}% chance of rain, so bring an umbrella.');
  }
  if (s.strongSun) {
    parts.add('Strong sun (UV ${s.uvMax.round()}): light colors help.');
  }
  parts.add("Open WeartherFit for today's outfit.");
  return parts.join(' ');
}

// ---------------------------------------------------------------------------
// Background entry point (WorkManager calls this, even if the app is closed)
// ---------------------------------------------------------------------------

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, input) async {
    // Lets plugins (http, shared_preferences, notifications) work in the
    // background isolate.
    DartPluginRegistrant.ensureInitialized();

    if (task != dailyWeatherTask || input == null) return true;
    try {
      final snap = await WeatherService().getToday(
        lat: (input['lat'] as num).toDouble(),
        lon: (input['lon'] as num).toDouble(),
        forceRefresh: true,
      );
      final isTest = input['test'] == true;
      await showWeatherNotice(snap, id: isTest ? 2 : 1);
      await _saveLastRun('sent');
      return true;
    } catch (e) {
      await _saveLastRun('failed: $e');
      return false; // WorkManager will retry later
    }
  });
}

/// Remembers how the last background run went, so Profile can show it.
Future<void> _saveLastRun(String result) async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_lastRunKey, [DateTime.now().toIso8601String(), result]);
  } catch (_) {
    // Only a note for testing; never let it break the notice.
  }
}

/// When the background notice last ran and what happened, or null if never.
Future<(DateTime, String)?> lastNoticeRun() async {
  final p = await SharedPreferences.getInstance();
  await p.reload(); // it was written by the background part of the app
  final saved = p.getStringList(_lastRunKey);
  if (saved == null || saved.length != 2) return null;
  return (DateTime.parse(saved[0]), saved[1]);
}

// ---------------------------------------------------------------------------
// Notifications
// ---------------------------------------------------------------------------

final _plugin = FlutterLocalNotificationsPlugin();

Future<void> _initNotifications() async {
  await _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
}

/// Ask for notification permission (Android 13+). Call this from the
/// "Want a morning heads-up?" screen when the user taps "Turn on notices".
/// Returns true if allowed.
Future<bool> requestNotificationPermission() async {
  await _initNotifications();
  final android = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  final granted = await android?.requestNotificationsPermission();
  return granted ?? false;
}

Future<void> showWeatherNotice(WeatherSnapshot s, {int id = 1}) async {
  await _initNotifications();
  await _plugin.show(
    id: id,
    title: buildNoticeTitle(s),
    body: buildNoticeText(s),
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'One morning notice with the weather and an outfit reminder',
        importance: Importance.defaultImportance,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Scheduling
// ---------------------------------------------------------------------------

/// Schedule (or re-schedule) the daily notice. Call after onboarding, and
/// again if the user changes their city or notice time in Profile.
/// Android may deliver it a bit late to save battery – the UI says "around".
Future<void> scheduleDailyNotice({
  required double lat,
  required double lon,
  int hour = 6,
  int minute = 30,
}) async {
  // Remove any old schedule first, so a new time/city always replaces it.
  await Workmanager().cancelByUniqueName(dailyWeatherTask);

  final now = DateTime.now();
  var first = DateTime(now.year, now.month, now.day, hour, minute);
  if (!first.isAfter(now)) first = first.add(const Duration(days: 1));

  await Workmanager().registerPeriodicTask(
    dailyWeatherTask,
    dailyWeatherTask,
    frequency: const Duration(hours: 24),
    initialDelay: first.difference(now),
    constraints: Constraints(networkType: NetworkType.connected),
    inputData: {'lat': lat, 'lon': lon},
  );
}

/// For the Profile switch "Morning weather notice" → off.
Future<void> cancelDailyNotice() async {
  if (kIsWeb) return;
  await Workmanager().cancelByUniqueName(dailyWeatherTask);
}

/// Sends one notice now, and one from the background about a minute later,
/// the same way the morning notice is sent.
Future<void> testNotice({required double lat, required double lon}) async {
  await showWeatherNotice(await WeatherService().getToday(lat: lat, lon: lon));
  await Workmanager().registerOneOffTask(
    _testTask,
    dailyWeatherTask,
    initialDelay: const Duration(minutes: 1),
    existingWorkPolicy: ExistingWorkPolicy.replace,
    constraints: Constraints(networkType: NetworkType.connected),
    inputData: {'lat': lat, 'lon': lon, 'test': true},
  );
}
