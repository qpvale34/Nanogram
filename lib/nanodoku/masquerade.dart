import 'dart:math' as math;

import 'package:flutter/material.dart';

class MaskPainter extends CustomPainter {
  const MaskPainter(this.style);
  final int style;

  @override
  void paint(Canvas canvas, Size size) {
    if (style <= 0) return;
    final tiny = size.width < 44;

    canvas.save();
    canvas.scale(size.width, size.height);

    final maskPath = _buildMaskPath(style);
    final leftEye = const Offset(0.355, 0.55);
    final rightEye = const Offset(0.655, 0.55);
    const eyeRadius = 0.095;

    final cutouts = Path()
      ..addOval(Rect.fromCircle(center: leftEye, radius: eyeRadius))
      ..addOval(Rect.fromCircle(center: rightEye, radius: eyeRadius));

    final combined = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(maskPath, Offset.zero)
      ..addPath(cutouts, Offset.zero);

    // Subtle drop shadow
    canvas.save();
    canvas.translate(0, 0.014);
    canvas.drawPath(
      combined,
      Paint()
        ..color = Colors.black.withValues(alpha: tiny ? 0.32 : 0.40)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, tiny ? 0.010 : 0.018),
    );
    canvas.restore();

    // Base fill
    final bounds = maskPath.getBounds();
    final (c1, c2, trimColor) = switch (style) {
      1 => (
        const Color(0xffc81432),
        const Color(0xff640516),
        const Color(0xffffdf7e),
      ),
      2 => (
        const Color(0xff9244ff),
        const Color(0xff3c1073),
        const Color(0xffffe28a),
      ),
      3 => (
        const Color(0xff18d6be),
        const Color(0xff084c63),
        const Color(0xffffdf7e),
      ),
      5 => (
        const Color(0xff29d4ff),
        const Color(0xff0b3b66),
        const Color(0xffd8f8ff),
      ),
      6 => (
        const Color(0xffff4122),
        const Color(0xff6b0909),
        const Color(0xffffd859),
      ),
      7 => (
        const Color(0xfff45bb8),
        const Color(0xff5e0d49),
        const Color(0xffffd6ec),
      ),
      _ => (
        const Color(0xff1d233d),
        const Color(0xff080a14),
        const Color(0xffe6eefc),
      ),
    };

    canvas.drawPath(
      combined,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c1, c2],
        ).createShader(bounds),
    );

    // Style-specific details (filigree, feathers, stars, gems, pearls)
    if (!tiny) {
      _paintDetails(canvas, style, trimColor);
    }

    // Gold / silver trim on outer contour and eye rims
    final trimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tiny ? 0.016 : 0.012
      ..strokeJoin = StrokeJoin.round
      ..color = trimColor;
    canvas.drawPath(maskPath, trimPaint);
    canvas.drawCircle(leftEye, eyeRadius, trimPaint);
    canvas.drawCircle(rightEye, eyeRadius, trimPaint);

    // Center bridge gem / pearl accent
    _paintCenterAccent(canvas, style, tiny);

    canvas.restore();
  }

  Path _buildMaskPath(int style) {
    final p = Path();
    switch (style) {
      case 2:
        // Violet butterfly: sculpted upper & lower wing lobes
        p.moveTo(0.505, 0.455);
        p.cubicTo(0.45, 0.40, 0.31, 0.36, 0.16, 0.34);
        p.cubicTo(0.11, 0.40, 0.14, 0.50, 0.21, 0.54);
        p.cubicTo(0.14, 0.58, 0.15, 0.67, 0.24, 0.67);
        p.cubicTo(0.35, 0.67, 0.45, 0.62, 0.505, 0.575);
        p.cubicTo(0.56, 0.62, 0.66, 0.67, 0.77, 0.67);
        p.cubicTo(0.86, 0.67, 0.87, 0.58, 0.80, 0.54);
        p.cubicTo(0.87, 0.50, 0.90, 0.40, 0.85, 0.34);
        p.cubicTo(0.70, 0.36, 0.56, 0.40, 0.505, 0.455);
        p.close();
      case 3:
        // Teal peacock: swept plume tips
        p.moveTo(0.505, 0.445);
        p.cubicTo(0.43, 0.41, 0.29, 0.39, 0.13, 0.31);
        p.cubicTo(0.15, 0.43, 0.18, 0.53, 0.23, 0.61);
        p.cubicTo(0.31, 0.68, 0.44, 0.63, 0.505, 0.575);
        p.cubicTo(0.57, 0.63, 0.70, 0.68, 0.78, 0.61);
        p.cubicTo(0.83, 0.53, 0.86, 0.43, 0.88, 0.31);
        p.cubicTo(0.72, 0.39, 0.58, 0.41, 0.505, 0.445);
        p.close();
      case 4:
        // Silver star midnight: sleek sharp-winged domino
        p.moveTo(0.505, 0.44);
        p.cubicTo(0.44, 0.42, 0.30, 0.40, 0.14, 0.35);
        p.cubicTo(0.17, 0.47, 0.20, 0.57, 0.25, 0.63);
        p.cubicTo(0.34, 0.67, 0.44, 0.62, 0.505, 0.575);
        p.cubicTo(0.57, 0.62, 0.67, 0.67, 0.76, 0.63);
        p.cubicTo(0.81, 0.57, 0.84, 0.47, 0.87, 0.35);
        p.cubicTo(0.71, 0.40, 0.57, 0.42, 0.505, 0.44);
        p.close();
      case 5:
        // Kutup / Northern lights: faceted ice-crown with angular temple peaks
        p.moveTo(0.505, 0.415);
        p.lineTo(0.39, 0.41);
        p.lineTo(0.24, 0.34);
        p.lineTo(0.13, 0.37);
        p.lineTo(0.19, 0.50);
        p.lineTo(0.16, 0.60);
        p.lineTo(0.28, 0.66);
        p.lineTo(0.42, 0.63);
        p.lineTo(0.505, 0.575);
        p.lineTo(0.59, 0.63);
        p.lineTo(0.73, 0.66);
        p.lineTo(0.85, 0.60);
        p.lineTo(0.82, 0.50);
        p.lineTo(0.88, 0.37);
        p.lineTo(0.77, 0.34);
        p.lineTo(0.62, 0.41);
        p.close();
      case 6:
        // Anka / Phoenix: sweeping flame-plume tips with scalloped cheek edges
        p.moveTo(0.505, 0.425);
        p.cubicTo(0.44, 0.38, 0.30, 0.34, 0.11, 0.27);
        p.cubicTo(0.15, 0.38, 0.18, 0.46, 0.14, 0.53);
        p.cubicTo(0.19, 0.58, 0.21, 0.65, 0.28, 0.67);
        p.cubicTo(0.37, 0.68, 0.45, 0.62, 0.505, 0.575);
        p.cubicTo(0.56, 0.62, 0.64, 0.68, 0.73, 0.67);
        p.cubicTo(0.80, 0.65, 0.82, 0.58, 0.87, 0.53);
        p.cubicTo(0.83, 0.46, 0.86, 0.38, 0.90, 0.27);
        p.cubicTo(0.71, 0.34, 0.57, 0.38, 0.505, 0.425);
        p.close();
      case 7:
        // Orkide / Orchid: organic rounded petal lobes
        p.moveTo(0.505, 0.445);
        p.cubicTo(0.43, 0.38, 0.28, 0.32, 0.17, 0.36);
        p.cubicTo(0.10, 0.40, 0.12, 0.51, 0.19, 0.56);
        p.cubicTo(0.16, 0.63, 0.23, 0.69, 0.32, 0.67);
        p.cubicTo(0.40, 0.65, 0.46, 0.61, 0.505, 0.575);
        p.cubicTo(0.55, 0.61, 0.61, 0.65, 0.69, 0.67);
        p.cubicTo(0.78, 0.69, 0.85, 0.63, 0.82, 0.56);
        p.cubicTo(0.89, 0.51, 0.91, 0.40, 0.84, 0.36);
        p.cubicTo(0.73, 0.32, 0.58, 0.38, 0.505, 0.445);
        p.close();
      default:
        // 1: Venetian red & gold filigree
        p.moveTo(0.505, 0.435);
        p.cubicTo(0.44, 0.40, 0.30, 0.39, 0.15, 0.36);
        p.cubicTo(0.16, 0.48, 0.20, 0.59, 0.26, 0.64);
        p.cubicTo(0.35, 0.67, 0.44, 0.62, 0.505, 0.58);
        p.cubicTo(0.57, 0.62, 0.66, 0.67, 0.75, 0.64);
        p.cubicTo(0.81, 0.59, 0.85, 0.48, 0.86, 0.36);
        p.cubicTo(0.71, 0.39, 0.57, 0.40, 0.505, 0.435);
        p.close();
    }
    return p;
  }

  void _paintDetails(Canvas canvas, int style, Color trimColor) {
    final filigree = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.008
      ..strokeCap = StrokeCap.round
      ..color = trimColor.withValues(alpha: 0.85);

    switch (style) {
      case 1:
        // Venetian gold filigree curls on temples
        for (final dir in [-1.0, 1.0]) {
          final cx = 0.505 + dir * 0.29;
          canvas.drawPath(
            Path()
              ..moveTo(cx, 0.44)
              ..quadraticBezierTo(cx + dir * 0.05, 0.40, cx + dir * 0.04, 0.47)
              ..quadraticBezierTo(cx + dir * 0.02, 0.51, cx - dir * 0.01, 0.48),
            filigree,
          );
          _drawPearl(canvas, Offset(0.505 + dir * 0.26, 0.42), 0.011);
          _drawPearl(canvas, Offset(0.505 + dir * 0.31, 0.40), 0.009);
        }
      case 2:
        // Violet butterfly wing veins + gems
        for (final dir in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(0.505 + dir * 0.23, 0.45)
              ..quadraticBezierTo(
                0.505 + dir * 0.29,
                0.40,
                0.505 + dir * 0.32,
                0.38,
              ),
            filigree,
          );
          _drawGem(
            canvas,
            Offset(0.505 + dir * 0.29, 0.41),
            0.016,
            const Color(0xff72f2ff),
          );
          _drawGem(
            canvas,
            Offset(0.505 + dir * 0.27, 0.61),
            0.012,
            const Color(0xffff7ce5),
          );
          _drawPearl(canvas, Offset(0.505 + dir * 0.21, 0.425), 0.009);
        }
      case 3:
        // Teal peacock ocelli (feather eyes) on swept plumes
        for (final dir in [-1.0, 1.0]) {
          final center = Offset(0.505 + dir * 0.30, 0.40);
          canvas.drawOval(
            Rect.fromCenter(center: center, width: 0.055, height: 0.040),
            Paint()..color = const Color(0xffffdf7e),
          );
          canvas.drawOval(
            Rect.fromCenter(center: center, width: 0.036, height: 0.026),
            Paint()..color = const Color(0xff0b3570),
          );
          canvas.drawOval(
            Rect.fromCenter(center: center, width: 0.016, height: 0.012),
            Paint()..color = const Color(0xff42ffd2),
          );
          _drawPearl(canvas, Offset(0.505 + dir * 0.22, 0.425), 0.009);
        }
      case 5:
        // Kutup / Northern lights: icy crystal facets + aurora gems
        for (final dir in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(0.505 + dir * 0.22, 0.43)
              ..lineTo(0.505 + dir * 0.29, 0.38)
              ..lineTo(0.505 + dir * 0.33, 0.43),
            filigree,
          );
          _drawGem(
            canvas,
            Offset(0.505 + dir * 0.28, 0.415),
            0.015,
            const Color(0xff8af4ff),
          );
          _drawPearl(canvas, Offset(0.505 + dir * 0.21, 0.435), 0.008);
        }
      case 6:
        // Anka / Phoenix: golden flame arcs + amber gems
        for (final dir in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(0.505 + dir * 0.22, 0.43)
              ..quadraticBezierTo(
                0.505 + dir * 0.29,
                0.38,
                0.505 + dir * 0.34,
                0.33,
              ),
            filigree,
          );
          _drawGem(
            canvas,
            Offset(0.505 + dir * 0.28, 0.40),
            0.015,
            const Color(0xffffc83d),
          );
          _drawPearl(canvas, Offset(0.505 + dir * 0.21, 0.43), 0.009);
        }
      case 7:
        // Orkide / Orchid: delicate petal veins + rose pearls
        for (final dir in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(0.505 + dir * 0.22, 0.43)
              ..quadraticBezierTo(
                0.505 + dir * 0.28,
                0.37,
                0.505 + dir * 0.32,
                0.40,
              ),
            filigree,
          );
          _drawGem(
            canvas,
            Offset(0.505 + dir * 0.28, 0.41),
            0.014,
            const Color(0xffff85d0),
          );
          _drawPearl(canvas, Offset(0.505 + dir * 0.25, 0.61), 0.009);
        }
      default:
        // Silver star midnight: 4-point stars + stardust
        for (final dir in [-1.0, 1.0]) {
          _drawStar(
            canvas,
            Offset(0.505 + dir * 0.29, 0.415),
            0.022,
            const Color(0xfff4f8ff),
          );
          _drawStar(
            canvas,
            Offset(0.505 + dir * 0.25, 0.605),
            0.013,
            const Color(0xffb9d2ff),
          );
          _drawPearl(canvas, Offset(0.505 + dir * 0.21, 0.43), 0.008);
        }
    }
  }

  void _paintCenterAccent(Canvas canvas, int style, bool tiny) {
    final center = const Offset(0.505, 0.49);
    final r = tiny ? 0.022 : 0.019;
    final color = switch (style) {
      1 => const Color(0xffff3b5c),
      2 => const Color(0xff6ef3ff),
      3 => const Color(0xff3cf7c8),
      5 => const Color(0xff8af4ff),
      6 => const Color(0xffffc83d),
      7 => const Color(0xffff85d0),
      _ => const Color(0xffeaf2ff),
    };
    _drawGem(canvas, center, r, color);
  }

  void _drawPearl(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xfffffaf0));
    canvas.drawCircle(
      c.translate(-r * 0.25, -r * 0.25),
      r * 0.35,
      Paint()..color = Colors.white,
    );
  }

  void _drawGem(Canvas canvas, Offset c, double r, Color color) {
    final diamond = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.85, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.85, c.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = color);
    canvas.drawPath(
      diamond,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.005
        ..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final rad = i.isEven ? r : r * 0.32;
      final pt = Offset(
        c.dx + math.cos(angle) * rad,
        c.dy + math.sin(angle) * rad,
      );
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = color);
  }

  @override
  bool shouldRepaint(MaskPainter old) => old.style != style;
}
