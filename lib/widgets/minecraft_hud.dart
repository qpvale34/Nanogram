import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';

/// Isometric 3D ore cube icon (or crisp X mark when [ore] is null).
class MinecraftOreCubeIcon extends StatelessWidget {
  const MinecraftOreCubeIcon({super.key, required this.ore, this.size = 24});

  final OreType? ore;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (ore == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF0F3562),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          'X',
          style: TextStyle(
            color: const Color(0xFFFDE68A),
            fontSize: size * 0.56,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    }

    return CustomPaint(
      size: Size.square(size),
      painter: _OreCubePainter(ore: ore!),
    );
  }
}

class _OreCubePainter extends CustomPainter {
  _OreCubePainter({required this.ore});

  final OreType ore;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path top = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.92, h * 0.28)
      ..lineTo(w * 0.5, h * 0.50)
      ..lineTo(w * 0.08, h * 0.28)
      ..close();

    final Path left = Path()
      ..moveTo(w * 0.08, h * 0.28)
      ..lineTo(w * 0.5, h * 0.50)
      ..lineTo(w * 0.5, h * 0.94)
      ..lineTo(w * 0.08, h * 0.72)
      ..close();

    final Path right = Path()
      ..moveTo(w * 0.5, h * 0.50)
      ..lineTo(w * 0.92, h * 0.28)
      ..lineTo(w * 0.92, h * 0.72)
      ..lineTo(w * 0.5, h * 0.94)
      ..close();

    canvas.drawPath(top, Paint()..color = ore.topColor);
    canvas.drawPath(left, Paint()..color = ore.baseColor);
    canvas.drawPath(right, Paint()..color = ore.sideColor);

    final Paint edge = Paint()
      ..color = ore.darkColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    canvas.drawPath(top, edge);
    canvas.drawPath(left, edge);
    canvas.drawPath(right, edge);

    final Paint vein = Paint()..color = ore.veinColor;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.22, h * 0.48, w * 0.12, h * 0.12),
      vein,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, h * 0.54, w * 0.12, h * 0.12),
      vein,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.22, w * 0.12, h * 0.10),
      vein,
    );
  }

  @override
  bool shouldRepaint(covariant _OreCubePainter oldDelegate) =>
      oldDelegate.ore != ore;
}
