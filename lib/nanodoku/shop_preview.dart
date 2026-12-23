import 'package:flutter/material.dart';

import '../viewer/voxel_canvas_3d.dart';
import 'campaign.dart';
import 'cat.dart';
import 'quests.dart';
import 'premium_access.dart';
import 'shop_catalog.dart';

class ShopPreview extends StatelessWidget {
  const ShopPreview(
    this.item, {
    super.key,
    required this.save,
    required this.size,
  });

  final ShopItem item;
  final Campaign save;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cat = CatJournal(save).favorite ?? Island.of(save.unlocked).index;
    final side = size.clamp(72.0, 160.0);
    final theme = premiumThemes[item.index.clamp(0, premiumThemes.length - 1)];

    final Widget art = switch (item.kind) {
      ShopKind.cat => Tabby(index: item.index, size: side),
      ShopKind.charm => Tabby(index: cat, size: side, charm: item.index),
      ShopKind.earring => Earring(item.index, side * .6),
      ShopKind.wing => Tabby(index: cat, size: side, wings: item.index),
      ShopKind.mask => Tabby(index: cat, size: side, mask: item.index),
      ShopKind.skin => IgnorePointer(
        child: VoxelTable(
          width: side * .82,
          count: 2,
          regions: const [0, 1, 2, 3],
          palette: const [
            Color(0xFF4FC3F7),
            Color(0xFF9575CD),
            Color(0xFFFFB74D),
            Color(0xFF81C784),
          ],
          tilted: true,
          tile: (_, _) => const SizedBox.shrink(),
          onSwipe: null,
          accent: theme.accent,
          skin: item.index,
        ),
      ),
      ShopKind.theme => _ThemeSwatch(theme: theme, size: side),
      ShopKind.timer => Icon(
        Icons.timer_outlined,
        size: side * .58,
        color: theme.accent,
      ),
      ShopKind.bundle => Tabby(
        index: cat,
        size: side,
        happy: true,
        wings: 2,
        mask: 1,
      ),
    };

    return SizedBox.square(
      dimension: side,
      child: Center(child: art),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.theme, required this.size});

  final PremiumThemeMeta theme;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cardSize = size * .72;
    return Container(
      width: cardSize,
      height: cardSize,
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(cardSize * .24),
        border: Border.all(color: theme.accent, width: 2.5),
      ),
      child: Center(
        child: Container(
          width: cardSize * .42,
          height: cardSize * .42,
          decoration: BoxDecoration(
            color: theme.accent,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
