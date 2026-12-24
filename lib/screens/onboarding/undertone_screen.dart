// Onboarding 3 – Undertone, and 3b – Undertone quick test
import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import 'comfort_screen.dart';

const _warmA = Color(0xFFD99A4D);
const _warmB = Color(0xFFC77340);
const _coolA = Color(0xFF8C99CC);
const _coolB = Color(0xFFBF8099);

class UndertoneScreen extends StatefulWidget {
  final bool editing;
  const UndertoneScreen({super.key, this.editing = false});

  @override
  State<UndertoneScreen> createState() => _UndertoneScreenState();
}

class _UndertoneScreenState extends State<UndertoneScreen> {
  late String _choice = appState.undertone;

  static const _options = [
    ('Warm', 'Golden or peachy. Gold jewelry looks better on you.', [_warmA, _warmB]),
    ('Cool', 'Pink or bluish. Silver jewelry looks better on you.', [_coolA, _coolB]),
    ('Neutral', 'A mix of both. Gold and silver both work.', [_warmA, _coolA]),
  ];

  void _continue() {
    appState.update(() => appState.undertone = _choice);
    if (widget.editing) {
      Navigator.pop(context);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ComfortScreen()));
    }
  }

  Future<void> _takeTest() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const UndertoneTestScreen()),
    );
    if (result != null && mounted) setState(() => _choice = result);
  }

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      step: widget.editing ? null : 3,
      showBack: true,
      actions: [PrimaryButton(label: widget.editing ? 'Save' : 'Continue', onPressed: _continue)],
      children: [
        Text("What's your undertone?", style: AppText.display),
        gap(8),
        Text('This decides whether warm or cool colors suit you best.', style: AppText.bodyMuted),
        gap(20),
        for (final (name, desc, colors) in _options) ...[
          OptionCard(
            leading: _Swatches(colors: colors),
            title: name,
            subtitle: desc,
            selected: _choice == name,
            onTap: () => setState(() => _choice = name),
          ),
          gap(12),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.accent, padding: EdgeInsets.zero),
            onPressed: _takeTest,
            child: const Text('Not sure? Take the 30-second test'),
          ),
        ),
      ],
    );
  }
}

class _Swatches extends StatelessWidget {
  final List<Color> colors;
  const _Swatches({required this.colors});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 54,
        height: 32,
        child: Stack(
          children: [
            for (var i = 0; i < colors.length; i++)
              Positioned(
                left: i * 22.0,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors[i],
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
// 3b – Quick test: 2 questions → Warm / Cool / Neutral
// ---------------------------------------------------------------------------

class UndertoneTestScreen extends StatefulWidget {
  const UndertoneTestScreen({super.key});

  @override
  State<UndertoneTestScreen> createState() => _UndertoneTestScreenState();
}

class _UndertoneTestScreenState extends State<UndertoneTestScreen> {
  static const _green = Color(0xFF5C804D);
  static const _blue = Color(0xFF4D5C9E);
  static const _gold = Color(0xFFD4AF37);
  static const _silver = Color(0xFFC0C0C0);

  // (question, tip, answers: (title, subtitle, result, swatch colors))
  static const _questions = [
    (
      'Look at the veins on your inner wrist in daylight. What color are they?',
      'Use natural light. Yellow indoor bulbs make everyone look warm.',
      [
        ('Mostly green', 'Likely warm undertone', 'Warm', [_green]),
        ('Mostly blue or purple', 'Likely cool undertone', 'Cool', [_blue]),
        ('Hard to tell / both', 'Likely neutral undertone', 'Neutral', [_green, _blue]),
      ],
    ),
    (
      'Which jewelry looks better against your skin?',
      'Think of rings or watches you or your family have tried.',
      [
        ('Gold', 'Likely warm undertone', 'Warm', [_gold]),
        ('Silver', 'Likely cool undertone', 'Cool', [_silver]),
        ('Both look fine', 'Likely neutral undertone', 'Neutral', [_gold, _silver]),
      ],
    ),
  ];

  int _q = 0;
  final _answers = <String?>[null, null];

  void _next() {
    if (_q < _questions.length - 1) {
      setState(() => _q++);
      return;
    }
    final warm = _answers.where((a) => a == 'Warm').length;
    final cool = _answers.where((a) => a == 'Cool').length;
    final result = warm > cool ? 'Warm' : (cool > warm ? 'Cool' : 'Neutral');
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final (question, tip, answers) = _questions[_q];
    final isLast = _q == _questions.length - 1;
    return FlowScaffold(
      title: 'Quick undertone test',
      actions: [
        PrimaryButton(
          label: isLast ? 'See my result' : 'Next question',
          onPressed: _answers[_q] == null ? null : _next,
        ),
      ],
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Question ${_q + 1} of ${_questions.length}', style: AppText.captionMuted),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text('Skip test', style: AppText.caption.copyWith(color: AppColors.accent)),
            ),
          ],
        ),
        gap(16),
        Text(question, style: AppText.subtitle),
        gap(16),
        NoteRow(
          icon: Icons.wb_sunny_outlined,
          text: tip,
          background: AppColors.heatSubtle,
          iconColor: AppColors.heat,
          textColor: AppColors.textPrimary,
        ),
        gap(20),
        for (final (title, subtitle, result, colors) in answers) ...[
          OptionCard(
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in colors) ...[
                  Container(
                    width: 6,
                    height: 32,
                    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
                  ),
                  hgap(4),
                ],
              ],
            ),
            title: title,
            subtitle: subtitle,
            selected: _answers[_q] == result,
            onTap: () => setState(() => _answers[_q] = result),
          ),
          gap(12),
        ],
      ],
    );
  }
}
