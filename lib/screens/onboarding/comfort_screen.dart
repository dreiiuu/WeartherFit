// Onboarding 4 – Comfort traits (also opened from Profile with editing: true)
import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import 'location_screen.dart';

class ComfortScreen extends StatefulWidget {
  final bool editing;
  const ComfortScreen({super.key, this.editing = false});

  @override
  State<ComfortScreen> createState() => _ComfortScreenState();
}

class _ComfortScreenState extends State<ComfortScreen> {
  late final Set<String> _picked = {...appState.comfort};

  void _continue({bool skip = false}) {
    if (!skip) {
      appState.update(() {
        appState.comfort
          ..clear()
          ..addAll(_picked);
      });
    }
    if (widget.editing) {
      Navigator.pop(context);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LocationScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      step: widget.editing ? null : 4,
      showBack: true,
      actions: [
        PrimaryButton(label: widget.editing ? 'Save' : 'Continue', onPressed: _continue),
        if (!widget.editing)
          TextButton(onPressed: () => _continue(skip: true), child: const Text('Skip for now')),
      ],
      children: [
        Text('What feels good to wear?', style: AppText.display),
        gap(8),
        Text('Pick any that apply. Your picks will get smarter as you give feedback.',
            style: AppText.bodyMuted),
        for (final group in comfortGroups.entries) ...[
          gap(20),
          Text(group.key, style: AppText.labelMuted),
          gap(10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final trait in group.value)
                WfChip(
                  label: trait,
                  selected: _picked.contains(trait),
                  onTap: () => setState(() {
                    if (!_picked.remove(trait)) _picked.add(trait);
                  }),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
