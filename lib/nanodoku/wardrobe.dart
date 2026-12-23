import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../viewer/voxel_canvas_3d.dart';
import 'cat.dart';
import 'premium_access.dart';

class Wardrobe extends StatelessWidget {
  const Wardrobe({
    super.key,
    required this.access,
    required this.onChanged,
    this.onLocked,
    this.accent = const Color(0xFF72F6E1),
  });

  final PremiumAccess access;
  final VoidCallback onChanged;
  final VoidCallback? onLocked;
  final Color accent;

  static const _gold = Color(0xFFFFD58A);

  @override
  Widget build(BuildContext context) {
    final maskNames = [
      context.tr('Yok', 'Off'),
      context.tr('Venedik', 'Venice'),
      context.tr('Kelebek', 'Butterfly'),
      context.tr('Tavus', 'Peacock'),
      context.tr('Gece', 'Night'),
    ];
    final skinNames = [
      context.tr('Klasik', 'Classic'),
      context.tr('Buz', 'Frost'),
      context.tr('Altın', 'Gold'),
      context.tr('Şeker', 'Sugar'),
      context.tr('Yıldız', 'Star'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('Maskeler', 'Masks'),
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(5, (i) {
            final open = i == 0 || access.active;
            final selected = access.mask == i;
            return _WardrobeCard(
              key: ValueKey('nano_mask_$i'),
              label: maskNames[i],
              selected: selected,
              locked: !open,
              accent: accent,
              onTap: open
                  ? () {
                      access.setMask(i);
                      onChanged();
                    }
                  : onLocked,
              preview: Tabby(size: 58, mask: i),
            );
          }),
        ),
        const SizedBox(height: 14),
        Text(
          context.tr('Tahta Görünümü', 'Board Skins'),
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(5, (i) {
            final open = i <= 1 || access.active;
            final selected = access.skin == i;
            return _WardrobeCard(
              key: ValueKey('nano_skin_$i'),
              label: skinNames[i],
              selected: selected,
              locked: !open,
              accent: accent,
              onTap: open
                  ? () {
                      access.setSkin(i);
                      onChanged();
                    }
                  : onLocked,
              preview: IgnorePointer(
                child: VoxelTable(
                  width: 58,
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
                  accent: accent,
                  skin: i,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _WardrobeCard extends StatelessWidget {
  const _WardrobeCard({
    super.key,
    required this.label,
    required this.selected,
    required this.locked,
    required this.accent,
    required this.onTap,
    required this.preview,
  });

  final String label;
  final bool selected;
  final bool locked;
  final Color accent;
  final VoidCallback? onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 96,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : Colors.white.withValues(alpha: 0.12),
            width: selected ? 2 : 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 62, child: Center(child: preview)),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (locked)
              const Positioned(
                top: 0,
                right: 0,
                child: Icon(
                  Icons.lock_rounded,
                  size: 14,
                  color: Wardrobe._gold,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
