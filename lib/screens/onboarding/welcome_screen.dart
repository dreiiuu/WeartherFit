// Onboarding 1 – Welcome
import 'package:material_ui/material_ui.dart';

import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import 'skin_tone_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      topPadding: 96,
      actions: [
        PrimaryButton(
          label: 'Get started',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SkinToneScreen()),
          ),
        ),
      ],
      children: [
        const Center(child: _HeroArt()),
        gap(28),
        Text('WeartherFit', style: AppText.display, textAlign: TextAlign.center),
        gap(10),
        Text(
          'Wear what the weather wants. Outfits that fit your skin, your weather, and your comfort.',
          style: AppText.bodyMuted,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Overlapping clothing-color circles (no people, no drawing needed).
class _HeroArt extends StatelessWidget {
  const _HeroArt();

  @override
  Widget build(BuildContext context) {
    Widget circle(double x, double y, double d, Color c) => Positioned(
          left: x,
          top: y,
          child: Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.9),
              shape: BoxShape.circle,
            ),
          ),
        );
    return SizedBox(
      width: 220,
      height: 200,
      child: Stack(
        children: [
          circle(20, 40, 120, const Color(0xFF1F3361)),
          circle(90, 20, 110, const Color(0xFFD4C2A3)),
          circle(60, 90, 100, const Color(0xFF6B7345)),
          circle(130, 100, 80, const Color(0xFF73212B)),
        ],
      ),
    );
  }
}
