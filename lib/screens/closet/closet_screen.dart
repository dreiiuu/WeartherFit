// Closet – grid with Tops/Bottoms/Layers tabs, color filter, empty state.
import 'package:material_ui/material_ui.dart';

import '../../models/clothing_item.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text.dart';
import '../../widgets/common.dart';
import '../../widgets/garment.dart';
import '../add_item/capture_screen.dart';
import 'item_detail_screen.dart';

class ClosetScreen extends StatefulWidget {
  const ClosetScreen({super.key});

  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen> {
  ItemCategory _tab = ItemCategory.top;
  Color? _colorFilter;

  void _add() => Navigator.push(context, MaterialPageRoute(builder: (_) => const CaptureScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final closet = appState.closet;
            final header = Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('My closet', style: AppText.title),
                Text('${closet.length} items', style: AppText.captionMuted),
              ],
            );

            if (closet.isEmpty) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(Space.screen, 32, Space.screen, 24),
                children: [
                  header,
                  gap(120),
                  const Center(child: IconCircle(icon: Icons.checkroom_outlined, size: 112)),
                  gap(16),
                  Text('Your closet is empty', style: AppText.title, textAlign: TextAlign.center),
                  gap(8),
                  Text(
                    'Add at least 1 top and 1 bottom to get outfit ideas. Start with 5, and add more anytime.',
                    style: AppText.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                  gap(16),
                  Center(child: FilledButton(onPressed: _add, child: const Text('Add first item'))),
                ],
              );
            }

            final inTab = closet.where((i) => i.category == _tab).toList();
            final colors = <int, Color>{for (final i in inTab) i.color.toARGB32(): i.color};
            final shown = _colorFilter == null
                ? inTab
                : inTab.where((i) => i.color == _colorFilter).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(Space.screen, 32, Space.screen, 96),
              children: [
                header,
                gap(16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in ItemCategory.values)
                      WfChip(
                        label: '${c.label}s · ${closet.where((i) => i.category == c).length}',
                        selected: _tab == c,
                        onTap: () => setState(() {
                          _tab = c;
                          _colorFilter = null;
                        }),
                      ),
                  ],
                ),
                gap(16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Text('Color', style: AppText.captionMuted),
                      for (final c in colors.values) ...[
                        hgap(10),
                        GestureDetector(
                          onTap: () => setState(() => _colorFilter = _colorFilter == c ? null : c),
                          child: ColorDot(color: c, size: 22, selected: _colorFilter == c),
                        ),
                      ],
                    ],
                  ),
                ),
                gap(16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.82,
                  children: [for (final item in shown) _ItemTile(item: item)],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final ClothingItem item;
  const _ItemTile({required this.item});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item)),
        ),
        child: WfCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: GarmentPhoto(item: item, height: double.infinity)),
              gap(8),
              Text(item.name, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${item.type} · ${item.fabric}',
                  style: AppText.captionMuted, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      );
}
