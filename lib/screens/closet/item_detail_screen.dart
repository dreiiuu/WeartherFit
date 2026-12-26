// Closet – Item detail
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/clothing_item.dart';
import '../../services/photo_store.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import '../../widgets/garment.dart';
import '../add_item/confirm_colors_screen.dart';
import '../add_item/tag_details_screen.dart';

class ItemDetailScreen extends StatelessWidget {
  final ClothingItem item;
  const ItemDetailScreen({super.key, required this.item});

  String _lastWorn() {
    final w = item.lastWorn;
    if (w == null) return 'Not yet';
    final days = DateTime.now().difference(w).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    return '$days days ago';
  }

  Future<void> _changeColor(BuildContext context) async {
    final name = item.photo;
    Uint8List? photo;
    try {
      if (name != null) photo = await PhotoStore.load(name);
    } catch (_) {
      // The other ways to pick a color still work without the photo.
    }
    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfirmColorsScreen(
          // Edit a copy, so "Cancel" leaves the item as it was.
          draft: ClothingItem.fromJson(item.toJson()),
          photo: photo,
          editing: item,
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${item.name}?', style: AppText.title),
        content: Text('It will be removed from your closet and outfit picks.', style: AppText.bodyMuted),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      appState.update(() => appState.closet.remove(item));
      final photo = item.photo;
      if (photo != null) await PhotoStore.delete(photo);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => FlowScaffold(
        title: item.name,
        actions: [
          SecondaryButton(
            label: 'Edit details',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => TagDetailsScreen(item: item, isNew: false)),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => _delete(context),
            child: const Text('Delete item'),
          ),
        ],
        children: [
          GarmentPhoto(item: item, height: 240, garmentSize: 160),
          gap(16),
          Row(
            children: [
              ColorDot(color: item.color, size: 20),
              hgap(8),
              Expanded(child: Text(item.colorName, style: AppText.label)),
              TextButton(
                onPressed: () => _changeColor(context),
                child: const Text('Change color'),
              ),
            ],
          ),
          gap(12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in [item.category.label, item.type, item.fabric, item.fit]) WfChip(label: t),
            ],
          ),
          gap(16),
          Row(
            children: [
              Expanded(child: _Stat(label: 'Last worn', value: _lastWorn())),
              hgap(12),
              Expanded(child: _Stat(label: 'Times worn', value: '${item.timesWorn}')),
            ],
          ),
          gap(16),
          WfCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Expanded(child: Text('Never suggest this', style: AppText.label)),
                Switch(
                  value: item.neverSuggest,
                  onChanged: (v) => appState.update(() => item.neverSuggest = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => WfCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.captionMuted),
            gap(2),
            Text(value, style: AppText.subtitle),
          ],
        ),
      );
}
