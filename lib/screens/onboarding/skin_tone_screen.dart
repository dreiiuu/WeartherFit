// Onboarding 2 – Skin tone (also opened from Profile with editing: true)
import 'package:material_ui/material_ui.dart';

import '../../data/sample_closet.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import 'undertone_screen.dart';

class SkinToneScreen extends StatefulWidget {
  final bool editing;
  const SkinToneScreen({super.key, this.editing = false});

  @override
  State<SkinToneScreen> createState() => _SkinToneScreenState();
}

class _SkinToneScreenState extends State<SkinToneScreen> {
  late int _tone = appState.skinTone;

  void _continue() {
    appState.update(() => appState.skinTone = _tone);
    if (widget.editing) {
      Navigator.pop(context);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const UndertoneScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      step: widget.editing ? null : 2,
      showBack: true,
      actions: [PrimaryButton(label: widget.editing ? 'Save' : 'Continue', onPressed: _continue)],
      children: [
        Text('Pick the shade closest to your skin', style: AppText.display),
        gap(8),
        Text('We use this to suggest colors that flatter you. You can change it anytime.',
            style: AppText.bodyMuted),
        gap(24),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (var i = 0; i < skinTones.length; i++)
              GestureDetector(
                onTap: () => setState(() => _tone = i + 1),
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: skinTones[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _tone == i + 1 ? AppColors.accent : AppColors.border,
                          width: _tone == i + 1 ? 3 : 1,
                        ),
                      ),
                    ),
                    gap(6),
                    Text('${i + 1}',
                        style: AppText.caption.copyWith(
                          color: _tone == i + 1 ? AppColors.accent : AppColors.textSecondary,
                        )),
                  ],
                ),
              ),
          ],
        ),
        gap(24),
        WfCard(
          child: Row(
            children: [
              ColorDot(color: skinTones[_tone - 1], size: 40),
              hgap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Shade $_tone selected', style: AppText.subtitle),
                    gap(2),
                    Text('Tip: check in natural daylight, not under yellow lights.',
                        style: AppText.captionMuted),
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
