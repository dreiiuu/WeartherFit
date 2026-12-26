// Onboarding 5 – Location, and 5b – Type my city
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/daily_notice.dart';
import '../../services/weather_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import 'notice_setup_screen.dart';

class LocationScreen extends StatelessWidget {
  const LocationScreen({super.key});

  void _typeCity(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const TypeCityScreen()));

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      step: 5,
      showBack: true,
      actions: [
        PrimaryButton(
          label: 'Allow location',
          onPressed: () {
            // GPS (geolocator) comes in a later step; typing the city works now.
            showSnack(context, 'GPS comes in a later update. Type your city for now.');
            _typeCity(context);
          },
        ),
        SecondaryButton(label: 'Type my city instead', onPressed: () => _typeCity(context)),
      ],
      children: [
        gap(8),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconCircle(
              icon: Icons.wb_sunny_outlined,
              background: AppColors.heatSubtle,
              foreground: AppColors.heat,
            ),
            SizedBox(width: 8),
            IconCircle(
              icon: Icons.water_drop_outlined,
              background: AppColors.coolSubtle,
              foreground: AppColors.cool,
            ),
          ],
        ),
        gap(28),
        Text('We use your real weather, not just the forecast', style: AppText.display),
        gap(8),
        Text(
          '32°C with 80% humidity feels very different from a dry 32°C. '
          'Your location lets us use the feels-like temperature.',
          style: AppText.bodyMuted,
        ),
        gap(20),
        const NoteRow(icon: Icons.lock_outline, text: 'Your location and data stay on your phone.'),
      ],
    );
  }
}

class TypeCityScreen extends StatefulWidget {
  final bool editing;
  const TypeCityScreen({super.key, this.editing = false});

  @override
  State<TypeCityScreen> createState() => _TypeCityScreenState();
}

class _TypeCityScreenState extends State<TypeCityScreen> {
  final _service = WeatherService();
  final _controller = TextEditingController();
  Timer? _debounce;
  List<CityResult> _results = [];
  CityResult? _selected;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(text));
  }

  Future<void> _search(String text) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await _service.searchCity(text);
      if (!mounted) return;
      setState(() {
        _results = results;
        _selected = results.isNotEmpty ? results.first : null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not search right now. Check your internet.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _useCity() {
    final city = _selected;
    if (city == null) return;
    appState.update(() => appState.city = city);
    if (widget.editing) {
      // The morning notice has to use the new city too.
      if (appState.noticeOn) {
        scheduleDailyNotice(lat: city.lat, lon: city.lon).ignore();
      }
      Navigator.pop(context);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticeSetupScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return FlowScaffold(
      title: 'Your city',
      actions: [
        PrimaryButton(
          label: selected == null ? 'Choose a city' : 'Use ${selected.name}',
          onPressed: selected == null ? null : _useCity,
        ),
      ],
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onChanged,
          style: AppText.body,
          decoration: InputDecoration(
            hintText: 'Search your city or town',
            hintStyle: AppText.bodyMuted,
            prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
            filled: true,
            fillColor: AppColors.surface,
            enabledBorder: const OutlineInputBorder(
              borderRadius: Radii.input,
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: Radii.input,
              borderSide: BorderSide(color: AppColors.accent, width: 2),
            ),
          ),
        ),
        gap(16),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(_error!, style: AppText.caption.copyWith(color: AppColors.error)),
        if (_results.isNotEmpty)
          WfCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: Radii.card,
              child: Column(
                children: [
                  for (var i = 0; i < _results.length; i++)
                    _ResultRow(
                      city: _results[i],
                      selected: _results[i] == selected,
                      showDivider: i > 0,
                      onTap: () => setState(() => _selected = _results[i]),
                    ),
                ],
              ),
            ),
          ),
        gap(16),
        Text('We only use your city to get the weather. You can change it anytime in Profile.',
            style: AppText.captionMuted),
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  final CityResult city;
  final bool selected;
  final bool showDivider;
  final VoidCallback onTap;
  const _ResultRow({
    required this.city,
    required this.selected,
    required this.showDivider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.accentSubtle : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: showDivider
                  ? const Border(top: BorderSide(color: AppColors.border))
                  : null,
            ),
            child: Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 20, color: selected ? AppColors.accent : AppColors.textSecondary),
                hgap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(city.name, style: AppText.label),
                      Text(city.region, style: AppText.captionMuted),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
