// Add item – Tag details (also used for "Edit details" on an existing item).
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/clothing_item.dart';
import '../../services/photo_store.dart';
import '../../state/app_state.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import '../../widgets/garment.dart';

class TagDetailsScreen extends StatefulWidget {
  final ClothingItem item;
  final bool isNew;
  final Uint8List? photo; // new photo to save with the item
  const TagDetailsScreen({super.key, required this.item, required this.isNew, this.photo});

  @override
  State<TagDetailsScreen> createState() => _TagDetailsScreenState();
}

class _TagDetailsScreenState extends State<TagDetailsScreen> {
  late final _name = TextEditingController(text: widget.item.name);
  late ItemCategory _category = widget.item.category;
  late String _type = widget.item.type;
  late String _fabric = widget.item.fabric;
  late String _fit = widget.item.fit;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final i = widget.item;
    final photo = widget.photo;
    if (photo != null) {
      setState(() => _saving = true);
      try {
        final name = '${i.id}.jpg';
        await PhotoStore.save(name, photo);
        i.photo = name;
      } catch (_) {
        if (!mounted) return;
        setState(() => _saving = false);
        showSnack(context, "Couldn't save the photo. Your storage may be full.");
        return;
      }
      if (!mounted) return;
    }
    appState.update(() {
      i
        ..name = _name.text.trim().isEmpty ? i.name : _name.text.trim()
        ..category = _category
        ..type = _type
        ..fabric = _fabric
        ..fit = _fit;
      if (widget.isNew) appState.closet.add(i);
    });
    if (widget.isNew) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.popUntil(context, (route) => route.isFirst);
      messenger.showSnackBar(SnackBar(content: Text('${i.name} added to your closet')));
    } else {
      Navigator.pop(context);
    }
  }

  Widget _section(String title, List<String> options, String value, ValueChanged<String> onPick) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          gap(20),
          Text(title, style: AppText.labelMuted),
          gap(10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in options)
                WfChip(label: o, selected: o == value, onTap: () => setState(() => onPick(o))),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final types = typesByCategory[_category]!;
    return FlowScaffold(
      title: widget.isNew ? 'Tag this item' : 'Edit details',
      actions: [PrimaryButton(label: widget.isNew ? 'Save to closet' : 'Save changes', onPressed: _saving ? null : _save)],
      children: [
        WfCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(width: 64, child: GarmentPhoto(
                  item: widget.item, height: 64, garmentSize: 44, unsavedPhoto: widget.photo)),
              hgap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _name,
                      style: AppText.subtitle,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'Name this item',
                      ),
                    ),
                    Row(
                      children: [
                        ColorDot(color: widget.item.color, size: 16),
                        hgap(6),
                        Text(widget.item.colorName, style: AppText.captionMuted),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _section('Category', [for (final c in ItemCategory.values) c.label], _category.label, (v) {
          _category = ItemCategory.values.firstWhere((c) => c.label == v);
          final newTypes = typesByCategory[_category]!;
          if (!newTypes.contains(_type)) _type = newTypes.first;
        }),
        _section('Type', types, _type, (v) => _type = v),
        _section('Fabric', fabrics, _fabric, (v) => _fabric = v),
        _section('Fit', fits, _fit, (v) => _fit = v),
      ],
    );
  }
}
