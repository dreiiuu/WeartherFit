// Today – live weather, setting toggle, outfit picks, feedback sheet.
// Includes the Figma states: offline, not enough items, out of suggestions,
// worn confirmation.
import 'package:material_ui/material_ui.dart';

import '../../data/sample_closet.dart';
import '../../logic/outfit_picker.dart';
import '../../logic/taste.dart';
import '../../models/clothing_item.dart';
import '../../services/weather_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import '../../widgets/garment.dart';
import '../add_item/capture_screen.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final _service = WeatherService();
  WeatherSnapshot? _weather;
  String? _weatherError;
  bool _loading = true;
  WearSetting _setting = WearSetting.commute;

  /// How many outfits to offer before "You've seen all good combos".
  static const _perRound = 3;
  int _rejected = 0; // in this round
  Outfit? _wornOutfit; // keeps showing after "Wear this"
  bool _leastWorn = false;
  String _cityKey = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool force = false}) async {
    _cityKey = '${appState.city.lat},${appState.city.lon}';
    setState(() => _loading = true);
    try {
      final w = await _service.getToday(
        lat: appState.city.lat,
        lon: appState.city.lon,
        forceRefresh: force,
      );
      if (mounted) {
        setState(() {
        _weather = w;
        _weatherError = null;
      });
      }
    } catch (_) {
      if (mounted) setState(() => _weatherError = "Couldn't get the weather yet. Pull down to retry.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String get _dateLabel {
    final d = DateTime.now();
    return '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';
  }

  void _wear(Outfit o) {
    final before = (o.top.lastWorn, o.top.timesWorn, o.bottom.lastWorn, o.bottom.timesWorn);
    appState.update(() {
      for (final i in [o.top, o.bottom]) {
        i.lastWorn = DateTime.now();
        i.timesWorn++;
      }
      appState.feedback.add(FeedbackEntry(
        topId: o.top.id, bottomId: o.bottom.id, liked: true, feelsLike: _weather?.feelsLike));
    });
    setState(() => _wornOutfit = o);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text("Logged! We'll remember you liked this."),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            appState.update(() {
              o.top.lastWorn = before.$1;
              o.top.timesWorn = before.$2;
              o.bottom.lastWorn = before.$3;
              o.bottom.timesWorn = before.$4;
              if (appState.feedback.isNotEmpty) appState.feedback.removeLast();
            });
            if (mounted) setState(() => _wornOutfit = null);
          },
        ),
      ));
  }

  Future<void> _reject(Outfit o) async {
    final reasons = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
      builder: (_) => const _FeedbackSheet(),
    );
    if (reasons == null) return;
    appState.update(() => appState.feedback.add(FeedbackEntry(
          topId: o.top.id,
          bottomId: o.bottom.id,
          liked: false,
          reasons: reasons,
          feelsLike: _weather?.feelsLike,
        )));
    if (!mounted) return;
    setState(() => _rejected++);
    showSnack(context, learnedMessage(reasons, _weather?.feelsLike));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            // Home city changed in Profile → fetch that city's weather.
            final key = '${appState.city.lat},${appState.city.lon}';
            if (key != _cityKey && !_loading) {
              WidgetsBinding.instance.addPostFrameCallback((_) => _load(force: true));
            }
            final outfits = pickOutfits(
              closet: appState.closet,
              weather: _weather,
              setting: _setting,
              comfort: appState.comfort,
              undertone: appState.undertone,
              skin: skinTones[appState.skinTone - 1],
              feedback: appState.feedback,
              leastWornFirst: _leastWorn,
            );
            return RefreshIndicator(
              onRefresh: () => _load(force: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Space.screen, 32, Space.screen, 24),
                children: [
                  Text(_greeting, style: AppText.title),
                  gap(4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                      hgap(4),
                      Text('$_dateLabel · ${appState.city.name}', style: AppText.captionMuted),
                    ],
                  ),
                  gap(14),
                  _WeatherCard(weather: _weather, loading: _loading, error: _weatherError),
                  gap(14),
                  _SettingToggle(
                    value: _setting,
                    onChanged: (s) => setState(() {
                      _setting = s;
                      _rejected = 0;
                      _leastWorn = false;
                      _wornOutfit = null;
                    }),
                  ),
                  gap(14),
                  ..._picksSection(outfits),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _picksSection(List<Outfit> outfits) {
    final tops = appState.closet.where((i) => i.category == ItemCategory.top).length;
    final bottoms = appState.closet.where((i) => i.category == ItemCategory.bottom).length;
    final worn = _wornOutfit;
    final hasOutfit = worn != null || (outfits.isNotEmpty && _rejected < _perRound);

    Widget title(String right) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Today's picks", style: AppText.subtitle),
            Text(right, style: AppText.captionMuted),
          ],
        );

    if (tops == 0 || bottoms == 0) {
      return [
        title(''),
        gap(12),
        _NeedItemsCard(
          tops: tops,
          bottoms: bottoms,
          onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CaptureScreen())),
        ),
      ];
    }
    if (!hasOutfit) {
      return [
        title('0 left'),
        gap(12),
        _MessageCard(
          icon: Icons.checkroom_outlined,
          title: "You've seen all good combos for today",
          body: 'Try your least-worn items, or add something new to your closet.',
          buttonLabel: 'Show least-worn items',
          onPressed: () => setState(() {
            _leastWorn = true;
            _rejected = 0;
          }),
        ),
      ];
    }
    // The list is scored again after every 👎, so the first one is always the best.
    final o = worn ?? outfits.first;
    return [
      title(worn != null ? '' : '${_rejected + 1} of $_perRound'),
      gap(12),
      _OutfitCard(
        outfit: o,
        worn: worn != null,
        onWear: () => _wear(o),
        onReject: () => _reject(o),
      ),
    ];
  }
}

// ---------------------------------------------------------------------------

class _WeatherCard extends StatelessWidget {
  final WeatherSnapshot? weather;
  final bool loading;
  final String? error;
  const _WeatherCard({required this.weather, required this.loading, required this.error});

  @override
  Widget build(BuildContext context) {
    final w = weather;
    if (w == null) {
      return Container(
        height: 110,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(color: AppColors.subtle, borderRadius: Radii.card),
        alignment: Alignment.center,
        child: loading
            ? const CircularProgressIndicator()
            : Text(error ?? '', style: AppText.captionMuted, textAlign: TextAlign.center),
      );
    }
    final offline = w.fromCache;
    final hot = w.feelsLike >= 33;
    final bg = offline ? AppColors.subtle : (hot ? AppColors.heatSubtle : AppColors.coolSubtle);
    final badgeBg = offline ? AppColors.border : (hot ? AppColors.heat : AppColors.cool);
    final badgeFg = offline ? AppColors.textSecondary : AppColors.onAccent;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: Radii.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Feels like', style: AppText.captionMuted),
                  Text('${w.feelsLike.round()}°C', style: AppText.display),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(999)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(offline ? Icons.wifi_off : Icons.wb_sunny_outlined, size: 16, color: badgeFg),
                    hgap(6),
                    Text(offline ? 'Offline' : heatLabel(w.heatLevel),
                        style: AppText.caption.copyWith(color: badgeFg)),
                  ],
                ),
              ),
            ],
          ),
          gap(8),
          Text(
            offline
                ? '${w.lastUpdatedLabel} · Showing saved weather'
                : 'Actual ${w.temperature.round()}°C  ·  Humidity ${w.humidity.round()}%  ·  Rain ${w.rainChanceMax}%',
            style: AppText.captionMuted,
          ),
        ],
      ),
    );
  }
}

class _SettingToggle extends StatelessWidget {
  final WearSetting value;
  final ValueChanged<WearSetting> onChanged;
  const _SettingToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.subtle, borderRadius: BorderRadius.circular(999)),
        child: Row(
          children: [
            for (final s in WearSetting.values)
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s == value ? AppColors.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: s == value ? Shadows.card : null,
                    ),
                    child: Text(
                      s.label,
                      style: AppText.label.copyWith(
                        color: s == value ? AppColors.textPrimary : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _OutfitCard extends StatelessWidget {
  final Outfit outfit;
  final bool worn;
  final VoidCallback onWear;
  final VoidCallback onReject;
  const _OutfitCard({
    required this.outfit,
    required this.worn,
    required this.onWear,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final layerNote = outfit.layerNote;
    return WfCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final item in [outfit.top, outfit.bottom]) ...[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GarmentPhoto(item: item, height: 92),
                      gap(8),
                      Text(item.name, style: AppText.captionMuted, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (item == outfit.top) hgap(12),
              ],
            ],
          ),
          gap(14),
          Row(
            children: [
              ColorDot(color: outfit.top.color),
              hgap(4),
              ColorDot(color: outfit.bottom.color),
              hgap(8),
              Text('+', style: AppText.labelMuted),
              hgap(8),
              ColorDot(color: skinTones[appState.skinTone - 1]),
              hgap(8),
              Expanded(
                child: Text(outfit.colorNote, style: AppText.captionMuted),
              ),
            ],
          ),
          gap(14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final w in outfit.why) WfChip(label: w)],
          ),
          if (layerNote != null) ...[
            gap(14),
            NoteRow(
              icon: Icons.ac_unit,
              text: layerNote,
              background: AppColors.coolSubtle,
              iconColor: AppColors.cool,
              textColor: AppColors.cool,
            ),
          ],
          gap(14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: worn ? null : onWear,
                  child: Text(worn ? 'Logged for today' : 'Wear this'),
                ),
              ),
              hgap(12),
              Opacity(
                opacity: worn ? 0.4 : 1,
                child: OutlinedButton(
                  onPressed: worn ? null : onReject,
                  style: OutlinedButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 48),
                    fixedSize: const Size(48, 48),
                  ),
                  child: const Icon(Icons.thumb_down_outlined, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet();

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  static const _reasons = [
    'Too hot', 'Too cold', 'Itchy fabric', 'Too tight', "Don't like the colors", 'Wore it recently',
  ];
  final _picked = <String>{};

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.screen, 12, Space.screen, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            gap(16),
            Text("What's off about this one?", style: AppText.title),
            gap(4),
            Text("We'll learn from this and adjust your next picks.", style: AppText.bodyMuted),
            gap(16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in _reasons)
                  WfChip(
                    label: r,
                    selected: _picked.contains(r),
                    onTap: () => setState(() {
                      if (!_picked.remove(r)) _picked.add(r);
                    }),
                  ),
              ],
            ),
            gap(20),
            PrimaryButton(label: 'Show another', onPressed: () => Navigator.pop(context, _picked)),
            Center(
              child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String buttonLabel;
  final VoidCallback onPressed;
  final Widget? extra;
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.onPressed,
    this.extra,
  });

  @override
  Widget build(BuildContext context) => WfCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          children: [
            IconCircle(icon: icon, size: 72),
            gap(12),
            Text(title, style: AppText.subtitle, textAlign: TextAlign.center),
            gap(6),
            Text(body, style: AppText.captionMuted, textAlign: TextAlign.center),
            if (extra != null) ...[gap(12), extra!],
            gap(16),
            PrimaryButton(label: buttonLabel, onPressed: onPressed),
          ],
        ),
      );
}

class _NeedItemsCard extends StatelessWidget {
  final int tops;
  final int bottoms;
  final VoidCallback onAdd;
  const _NeedItemsCard({required this.tops, required this.bottoms, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final needBottom = bottoms == 0 && tops > 0;
    final needTop = tops == 0 && bottoms > 0;
    final title = needBottom
        ? 'Add a bottom to get outfits'
        : (needTop ? 'Add a top to get outfits' : 'Add clothes to get outfits');
    final body = needBottom
        ? "You have $tops tops but no pants or shorts yet. Add at least one bottom and we'll start pairing."
        : (needTop
            ? "You have $bottoms bottoms but no tops yet. Add at least one top and we'll start pairing."
            : 'Add at least 1 top and 1 bottom. Start with 5, and add more anytime.');

    Widget check(String label, bool ok) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ok ? Icons.check : Icons.info_outline,
                size: 16, color: ok ? AppColors.accent : AppColors.heat),
            hgap(6),
            Text(label, style: AppText.caption.copyWith(color: ok ? AppColors.accent : AppColors.textSecondary)),
          ],
        );

    return _MessageCard(
      icon: Icons.checkroom_outlined,
      title: title,
      body: body,
      buttonLabel: needBottom ? 'Add a bottom' : (needTop ? 'Add a top' : 'Add first item'),
      onPressed: onAdd,
      extra: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          check('Tops $tops/1', tops > 0),
          hgap(16),
          check('Bottoms $bottoms/1', bottoms > 0),
        ],
      ),
    );
  }
}
