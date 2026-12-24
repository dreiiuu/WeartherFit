// Setup – Morning notice (last onboarding step)
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../services/daily_notice.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import '../home_shell.dart';

/// Turns the daily notice on or off. Returns true if it is now on.
/// Shared with the Profile switch.
Future<bool> setDailyNotice(BuildContext context, bool on) async {
  if (kIsWeb) {
    showSnack(context, 'Morning notices work in the Android app, not in the browser.');
    return false;
  }
  try {
    if (!on) {
      await cancelDailyNotice();
      appState.update(() => appState.noticeOn = false);
      return false;
    }
    final allowed = await requestNotificationPermission();
    if (!allowed) {
      if (context.mounted) showSnack(context, 'Notifications are blocked. Allow them in Settings.');
      return false;
    }
    await scheduleDailyNotice(lat: appState.city.lat, lon: appState.city.lon);
    appState.update(() => appState.noticeOn = true);
    return true;
  } catch (_) {
    if (context.mounted) showSnack(context, 'Could not set up the notice on this device.');
    return false;
  }
}

class NoticeSetupScreen extends StatelessWidget {
  const NoticeSetupScreen({super.key});

  void _finish(BuildContext context) {
    appState.update(() => appState.onboarded = true);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      topPadding: 56,
      actions: [
        PrimaryButton(
          label: 'Turn on notices',
          onPressed: () async {
            await setDailyNotice(context, true);
            if (context.mounted) _finish(context);
          },
        ),
        TextButton(onPressed: () => _finish(context), child: const Text('Not now')),
      ],
      children: [
        const Align(alignment: Alignment.centerLeft, child: IconCircle(icon: Icons.notifications_none)),
        gap(24),
        Text('Want a morning heads-up?', style: AppText.display),
        gap(8),
        Text(
          'One notice a day with the feels-like temperature and rain chance, '
          'so you know what to wear before you open your closet.',
          style: AppText.bodyMuted,
        ),
        gap(20),
        // Notification preview
        WfCard(
          padding: const EdgeInsets.all(14),
          radius: const BorderRadius.all(Radius.circular(20)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  hgap(6),
                  Text('WeartherFit · 6:31 AM', style: AppText.captionMuted),
                ],
              ),
              gap(6),
              Text('Today: 32°C, feels very hot', style: AppText.label),
              gap(2),
              Text(
                'Feels like up to 38°C. 70% chance of rain, so bring an umbrella. '
                "Open WeartherFit for today's outfit.",
                style: AppText.captionMuted,
              ),
            ],
          ),
        ),
        gap(16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: Radii.card,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.schedule, size: 20, color: AppColors.textPrimary),
              hgap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Notice time', style: AppText.label),
                    Text('Around 6:30 AM (may arrive a little later)', style: AppText.captionMuted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
