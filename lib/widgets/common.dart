// WeartherFit – shared widgets (match the Figma components).
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// White rounded card with the soft shadow.
class WfCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final BorderRadius radius;
  final Border? border;
  const WfCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.radius = Radii.card,
    this.border,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: radius,
          boxShadow: Shadows.card,
          border: border,
        ),
        child: child,
      );
}

/// The "Chip" component (Default / Selected).
class WfChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const WfChip({super.key, required this.label, this.selected = false, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.accentSubtle : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              label,
              style: AppText.label.copyWith(
                color: selected ? AppColors.accent : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      );
}

/// Full-width primary button.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const PrimaryButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: onPressed, child: Text(label)),
      );
}

/// Full-width secondary (outlined) button.
class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const SecondaryButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: OutlinedButton(onPressed: onPressed, child: Text(label)),
      );
}

/// Round color swatch ("Color Dot" component).
class ColorDot extends StatelessWidget {
  final Color color;
  final double size;
  final bool selected;
  const ColorDot({super.key, required this.color, this.size = 24, this.selected = false});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
            width: selected ? 3 : 1,
          ),
        ),
      );
}

/// Tinted circle with an icon inside (empty states, onboarding art).
class IconCircle extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color background;
  final Color foreground;
  const IconCircle({
    super.key,
    required this.icon,
    this.size = 96,
    this.background = AppColors.accentSubtle,
    this.foreground = AppColors.accent,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, color: foreground, size: size * 0.46),
      );
}

/// 5-step progress bar at the top of onboarding.
class OnboardingProgress extends StatelessWidget {
  final int step;
  final int total;
  const OnboardingProgress({super.key, required this.step, this.total = 5});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i <= step ? AppColors.accent : AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            if (i < total) hgap(6),
          ],
        ],
      );
}

/// Tinted note row (privacy note, tips).
class NoteRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color background;
  final Color iconColor;
  final Color textColor;
  const NoteRow({
    super.key,
    required this.icon,
    required this.text,
    this.background = AppColors.subtle,
    this.iconColor = AppColors.textSecondary,
    this.textColor = AppColors.textSecondary,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: background, borderRadius: Radii.input),
        child: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            hgap(8),
            Expanded(child: Text(text, style: AppText.caption.copyWith(color: textColor))),
          ],
        ),
      );
}

/// Standard screen layout: scrolling content + fixed bottom actions.
/// Used by onboarding and add-item screens.
class FlowScaffold extends StatelessWidget {
  final int? step; // onboarding progress (1–5), or null
  final String? title; // top bar title with back arrow, or null
  final bool showBack;
  final List<Widget> children;
  final List<Widget> actions;
  final double topPadding;
  const FlowScaffold({
    super.key,
    this.step,
    this.title,
    this.showBack = false,
    required this.children,
    this.actions = const [],
    this.topPadding = 32,
  });

  @override
  Widget build(BuildContext context) {
    final hasTopBar = title != null || showBack;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (hasTopBar)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    if (title != null) Expanded(child: Text(title!, style: AppText.title)),
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                    Space.screen, hasTopBar ? 12 : topPadding, Space.screen, 24),
                children: [
                  if (step != null) ...[OnboardingProgress(step: step!), gap(20)],
                  ...children,
                ],
              ),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.screen, 12, Space.screen, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) gap(4),
                      actions[i],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Selectable answer card (undertone options, test answers).
class OptionCard extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  const OptionCard({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.accentSubtle : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.card,
          side: BorderSide(
            color: selected ? AppColors.accent : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: Radii.card,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                leading,
                hgap(14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppText.subtitle),
                      gap(2),
                      Text(subtitle, style: AppText.captionMuted),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
