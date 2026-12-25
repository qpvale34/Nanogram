import 'package:flutter/material.dart';

import '../l10n/language.dart';

class NanoShortcuts extends StatelessWidget {
  const NanoShortcuts({
    super.key,
    required this.collection,
    required this.records,
    required this.premium,
    this.dark = false,
  });

  final VoidCallback collection, records, premium;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    const size = 29.0;
    final gold = dark ? const Color(0xffffd58a) : const Color(0xffa75b11);
    final gap = SizedBox(width: dark ? 4 : 14);
    final style = IconButton.styleFrom(
      fixedSize: Size.square(dark ? 48 : 52),
      padding: EdgeInsets.zero,
      foregroundColor: gold,
      backgroundColor: dark ? const Color(0x12ffd58a) : const Color(0xffffeaba),
      side: BorderSide(
        color: dark ? const Color(0x40ffd58a) : const Color(0xfffffbeb),
        width: dark ? 1 : 2,
      ),
    );

    Widget shortcut(
      String id,
      String label,
      VoidCallback action,
      Widget icon,
    ) => IconButton(
      key: ValueKey(id),
      tooltip: label,
      style: style,
      iconSize: size,
      onPressed: action,
      icon: icon,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        shortcut(
          'nano_records',
          context.tr('Kayıtlar ve rozetler', 'Records & badges'),
          records,
          const Icon(Icons.workspace_premium_rounded),
        ),
        gap,
        shortcut(
          'nano_collection',
          context.tr('Kedi Evi', 'Cat House'),
          collection,
          CustomPaint(size: const Size.square(size), painter: _CatHouse(gold)),
        ),
        gap,
        shortcut(
          'nano_premium',
          'Premium Shop',
          premium,
          const Icon(Icons.diamond_rounded),
        ),
      ],
    );
  }
}

// A cat-shaped doorway keeps the silhouette distinct from home navigation.
class _CatHouse extends CustomPainter {
  const _CatHouse(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32, size.height / 32);
    final paint = Paint()..color = color;
    final house = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(2, 13)
      ..lineTo(14.5, 3)
      ..quadraticBezierTo(16, 1.8, 17.5, 3)
      ..lineTo(30, 13)
      ..quadraticBezierTo(32, 16, 29, 16)
      ..lineTo(28, 16)
      ..lineTo(28, 27)
      ..quadraticBezierTo(28, 29, 26, 29)
      ..lineTo(6, 29)
      ..quadraticBezierTo(4, 29, 4, 27)
      ..lineTo(4, 16)
      ..lineTo(3, 16)
      ..quadraticBezierTo(0, 16, 2, 13)
      ..close()
      ..moveTo(9, 20)
      ..lineTo(9, 13)
      ..lineTo(14, 16)
      ..quadraticBezierTo(16, 15.5, 18, 16)
      ..lineTo(23, 13)
      ..lineTo(23, 20)
      ..cubicTo(25, 28, 7, 28, 9, 20)
      ..close();
    canvas.drawPath(house, paint);
    canvas.drawCircle(const Offset(13, 20.5), 1.1, paint);
    canvas.drawCircle(const Offset(19, 20.5), 1.1, paint);
  }

  @override
  bool shouldRepaint(_CatHouse oldDelegate) => oldDelegate.color != color;
}
