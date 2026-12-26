// Profile – style settings, morning notice, data (backup + reset).
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../data/sample_closet.dart';
import '../../services/daily_notice.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import '../onboarding/comfort_screen.dart';
import '../onboarding/location_screen.dart';
import '../onboarding/notice_setup_screen.dart';
import '../onboarding/skin_tone_screen.dart';
import '../onboarding/undertone_screen.dart';
import '../onboarding/welcome_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 28),
        title: Text('Delete everything?', style: AppText.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This removes all ${appState.closet.length} clothing items, your photos, '
              'your feedback, and your style settings from this phone. It can\'t be undone.',
              style: AppText.bodyMuted,
            ),
            gap(12),
            Text('Tip: export a backup first.', style: AppText.caption.copyWith(color: AppColors.accent)),
          ],
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await cancelDailyNotice();
    } catch (_) {
      // Still delete the data.
    }
    await appState.resetAll();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(Space.screen, 32, Space.screen, 24),
            children: [
              Text('Profile', style: AppText.title),
              gap(16),
              _Group(
                title: 'Your style',
                rows: [
                  _Row(
                    leading: ColorDot(color: skinTones[appState.skinTone - 1], size: 28),
                    label: 'Skin tone',
                    value: 'Shade ${appState.skinTone}',
                    onTap: () => _open(context, const SkinToneScreen(editing: true)),
                  ),
                  _Row(
                    label: 'Undertone',
                    value: appState.undertone,
                    onTap: () => _open(context, const UndertoneScreen(editing: true)),
                  ),
                  _Row(
                    label: 'Comfort',
                    value: appState.comfort.isEmpty ? 'Not set' : appState.comfort.join(' · '),
                    onTap: () => _open(context, const ComfortScreen(editing: true)),
                  ),
                  _Row(
                    label: 'Home city',
                    value: appState.city.name,
                    onTap: () => _open(context, const TypeCityScreen(editing: true)),
                  ),
                ],
              ),
              gap(16),
              _Group(
                title: 'Notifications',
                rows: [
                  _Row(
                    leading: const Icon(Icons.notifications_none, size: 20, color: AppColors.textPrimary),
                    label: 'Morning weather notice',
                    value: 'Every day around 6:30 AM',
                    trailing: Switch(
                      value: appState.noticeOn,
                      onChanged: (on) => setDailyNotice(context, on),
                    ),
                  ),
                  if (!kIsWeb && appState.noticeOn) const _TestNoticeRow(),
                ],
              ),
              gap(16),
              _Group(
                title: 'Your data',
                rows: [
                  _Row(
                    leading: const Icon(Icons.download_outlined, size: 20, color: AppColors.textPrimary),
                    label: 'Export backup',
                    value: 'Save a .zip of your closet',
                    onTap: () => showSnack(context, 'Backup export comes with the database update.'),
                  ),
                  _Row(
                    leading: const Icon(Icons.delete_outline, size: 20, color: AppColors.error),
                    label: 'Reset all data',
                    labelColor: AppColors.error,
                    showChevron: false,
                    onTap: () => _confirmReset(context),
                  ),
                ],
              ),
              gap(16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_outline, size: 14, color: AppColors.textSecondary),
                  hgap(8),
                  Expanded(
                    child: Text(
                      'Everything is stored only on this phone. Weather data by Open-Meteo.com',
                      style: AppText.captionMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sends a test notice, and shows how the last background run went.
class _TestNoticeRow extends StatefulWidget {
  const _TestNoticeRow();

  @override
  State<_TestNoticeRow> createState() => _TestNoticeRowState();
}

class _TestNoticeRowState extends State<_TestNoticeRow> with WidgetsBindingObserver {
  String _lastRun = 'Has not run in the background yet';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final run = await lastNoticeRun();
    if (run == null || !mounted) return;
    final (at, result) = run;
    final time = TimeOfDay.fromDateTime(at).format(context);
    setState(() => _lastRun = 'Last: ${at.month}/${at.day}, $time, $result');
  }

  Future<void> _test() async {
    if (_busy) return;
    _busy = true;
    try {
      await testNotice(lat: appState.city.lat, lon: appState.city.lon);
      if (mounted) showSnack(context, 'Sent one now. Close the app: another comes in 1 to 3 minutes.');
    } catch (e) {
      if (mounted) showSnack(context, 'Test failed: $e');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => _Row(
        leading: const Icon(Icons.notifications_active_outlined, size: 20, color: AppColors.textPrimary),
        label: 'Send a test notice',
        value: _lastRun,
        onTap: _test,
      );
}

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> rows;
  const _Group({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.labelMuted),
          gap(8),
          WfCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: Radii.card,
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.border),
                    rows[i],
                  ],
                ],
              ),
            ),
          ),
        ],
      );
}

class _Row extends StatelessWidget {
  final Widget? leading;
  final String label;
  final String? value;
  final Color labelColor;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  const _Row({
    this.leading,
    required this.label,
    this.value,
    this.labelColor = AppColors.textPrimary,
    this.trailing,
    this.showChevron = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                if (leading != null) ...[leading!, hgap(12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: AppText.label.copyWith(color: labelColor)),
                      if (value != null)
                        Text(value!, style: AppText.captionMuted, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (trailing != null)
                  trailing!
                else if (showChevron && onTap != null)
                  const Icon(Icons.chevron_right, size: 20, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      );
}
