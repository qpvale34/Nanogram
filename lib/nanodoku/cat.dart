import 'package:flutter/material.dart';

/// Amber tabby, drawn in a 64-unit square at the tile's native resolution.
class Tabby extends StatelessWidget {
  const Tabby({super.key, this.size = 32, this.happy = false});
  final double size;
  final bool happy;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _TabbyPainter(happy));
}

class _TabbyPainter extends CustomPainter {
  const _TabbyPainter(this.happy);
  final bool happy;
  static const ink = Color(0xff302033);
  static const cream = Color(0xfffff3d0);
  static const orange = Color(0xffffa044);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    final brush = Paint();
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final face = Path()
      ..moveTo(7, 30)
      ..quadraticBezierTo(5, 16, 9, 7)
      ..quadraticBezierTo(12, 3, 24, 16)
      ..quadraticBezierTo(32, 14, 40, 16)
      ..quadraticBezierTo(52, 3, 55, 7)
      ..quadraticBezierTo(59, 16, 57, 30)
      ..cubicTo(67, 46, 53, 58, 32, 58)
      ..cubicTo(11, 58, -3, 46, 7, 30)
      ..close();
    canvas.drawPath(face.shift(const Offset(0, 2)), brush..color = ink);
    canvas.drawPath(face, brush..color = orange);
    canvas.drawPath(face, line);
    canvas.drawOval(const Rect.fromLTWH(16, 37, 32, 19), brush..color = cream);
    for (final x in [25.0, 32.0, 39.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 2.5, 17)
          ..lineTo(x + 2.5, 17)
          ..lineTo(x, x == 32 ? 27 : 23)
          ..close(),
        brush..color = const Color(0xffc45728),
      );
    }
    for (final side in [-1, 1]) {
      canvas.save();
      canvas.translate(32, 0);
      canvas.scale(side.toDouble(), 1);
      canvas.drawPath(
        Path()
          ..moveTo(13, 19)
          ..lineTo(21, 11)
          ..lineTo(21, 24)
          ..close(),
        brush..color = const Color(0xffff7181),
      );
      canvas.drawOval(
        const Rect.fromLTWH(16, 40, 8, 4),
        brush..color = const Color(0xffff7162),
      );
      if (happy) {
        canvas.drawPath(
          Path()
            ..moveTo(6, 35)
            ..quadraticBezierTo(11, 27, 16, 35),
          line,
        );
      } else {
        canvas.drawCircle(const Offset(11, 33), 6, brush..color = ink);
        canvas.drawCircle(
          const Offset(9, 31),
          2.3,
          brush..color = Colors.white,
        );
      }
      canvas.drawPath(
        Path()
          ..moveTo(0, 44)
          ..quadraticBezierTo(3, 50, 7, 46),
        line..strokeWidth = 2,
      );
      canvas.restore();
    }
    canvas.drawPath(
      Path()
        ..moveTo(28, 41)
        ..quadraticBezierTo(32, 39, 36, 41)
        ..lineTo(32, 45)
        ..close(),
      brush..color = ink,
    );
  }

  @override
  bool shouldRepaint(_TabbyPainter oldDelegate) => oldDelegate.happy != happy;
}
