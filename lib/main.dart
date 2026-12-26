// WeartherFit – app entry point.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:workmanager/workmanager.dart';

import 'screens/home_shell.dart';
import 'screens/onboarding/welcome_screen.dart';
import 'services/daily_notice.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Background tasks (morning notice) only exist on the phone, not in a browser.
  if (!kIsWeb) {
    try {
      await Workmanager().initialize(callbackDispatcher);
    } catch (_) {
      // Keep the app usable even if background setup fails.
    }
  }

  await appState.load();

  // Set the morning notice again on every launch. Android can drop it after an
  // update, or if the phone's battery saver closes the app.
  if (!kIsWeb && appState.noticeOn) {
    try {
      await scheduleDailyNotice(lat: appState.city.lat, lon: appState.city.lon);
    } catch (_) {
      // Same as above: never block the app from opening.
    }
  }
  runApp(const WeartherFitApp());
}

class WeartherFitApp extends StatelessWidget {
  const WeartherFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WeartherFit',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: appState.onboarded ? const HomeShell() : const WelcomeScreen(),
    );
  }
}
