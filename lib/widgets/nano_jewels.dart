import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Paints one of 4 original premium Nanogram collectible jewels onto a
/// 0..100 artboard [canvas] with a transparent background.
/// Caller handles scaling to widget size.
void paintNanoJewel(Canvas canvas, int index) {
  switch (index) {
    case 0:
      _paintWingedRubyHeart(canvas);
      _cutRuby(canvas);
      break;
    case 1:
      _paintJeweledIceFox(canvas);
      break;
    case 2:
      _paintOrnateGoldCompass(canvas);
      canvas.save();
      canvas.translate(50, 54);
      for (var i = 0; i < 40; i++) {
        final major = i % 5 == 0;
        canvas.drawLine(
          const Offset(0, -26.4),
          Offset(0, major ? -23.4 : -25.1),
          Paint()
            ..strokeWidth = (major ? .82 : .36)
            ..color = const Color(0xfffce295),
        );
        canvas.rotate(math.pi / 20);
      }
      canvas.restore();
      break;
    case 3:
      _paintLuminousMoonButterfly(canvas);
      for (final direction in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(50, 50);
        canvas.scale(direction, 1);
        final vein = Paint()
          ..color = const Color(0x9ffff3cc)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .52;
        canvas.drawPath(
          Path()
            ..moveTo(3, 0)
            ..quadraticBezierTo(22, -7, 36, -19)
            ..moveTo(10, -3)
            ..quadraticBezierTo(21, -11, 20, -22)
            ..moveTo(12, -4)
            ..quadraticBezierTo(26, -4, 33, -10)
            ..moveTo(3, 2)
            ..quadraticBezierTo(9, 14, 14, 19),
          vein,
        );
        for (final pt in const [
          Offset(31, -23),
          Offset(34, -16),
          Offset(23, 13),
          Offset(9, 23),
        ]) {
          _drawSparkle(canvas, pt, 1.35, const Color(0xfffffbe4));
        }
        canvas.restore();
      }
      break;
    default:
      _paintWingedRubyHeart(canvas);
      _cutRuby(canvas);
      break;
  }
}

void _drawSoftShadow(
  Canvas canvas,
  Path path,
  Color color, {
  double dx = 0,
  double dy = 2.2,
  double sigma = 2.5,
}) {
  canvas.save();
  canvas.translate(dx, dy);
  canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
  );
  canvas.restore();
}

void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
  final p = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
    ..close();
  canvas.drawPath(p, Paint()..color = color);
}

// ============================================================================
// 0: WINGED RUBY HEART BROOCH
// ============================================================================
void _paintWingedRubyHeart(Canvas canvas) {
  final goldGrad = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF0A8), Color(0xFFD49A2A), Color(0xFF7D4E0B)],
    stops: [0.0, 0.5, 1.0],
  );
  final wingGrad = const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFCE0), Color(0xFFE8B948), Color(0xFF9C6615)],
  );

  // Wings (mirrored)
  for (final sign in [-1.0, 1.0]) {
    canvas.save();
    canvas.translate(50, 50);
    canvas.scale(sign, 1.0);
    canvas.translate(-50, -50);

    final wing = Path()
      ..moveTo(34, 42)
      ..cubicTo(24, 24, 10, 20, 6, 26)
      ..cubicTo(11, 34, 18, 38, 28, 44)
      ..cubicTo(16, 42, 9, 44, 10, 50)
      ..cubicTo(16, 54, 24, 54, 32, 54)
      ..cubicTo(22, 57, 17, 61, 19, 65)
      ..cubicTo(25, 66, 32, 62, 38, 58)
      ..close();

    _drawSoftShadow(canvas, wing, const Color(0x443B0612), dy: 2.0, sigma: 2.0);
    canvas.drawPath(
      wing,
      Paint()
        ..shader = wingGrad.createShader(const Rect.fromLTWH(6, 20, 34, 46)),
    );
    canvas.drawPath(
      wing,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFFFFF4C2),
    );

    // Feather inner rib
    final rib = Path()
      ..moveTo(32, 46)
      ..quadraticBezierTo(20, 34, 12, 28)
      ..moveTo(32, 50)
      ..quadraticBezierTo(21, 47, 14, 48);
    canvas.drawPath(
      rib,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x99FFF7D6),
    );
    canvas.restore();
  }

  // Heart bezel
  final heartBezel = Path()
    ..moveTo(50, 79)
    ..cubicTo(24, 62, 22, 36, 35, 28)
    ..cubicTo(43, 23, 49, 29, 50, 34)
    ..cubicTo(51, 29, 57, 23, 65, 28)
    ..cubicTo(78, 36, 76, 62, 50, 79)
    ..close();

  _drawSoftShadow(
    canvas,
    heartBezel,
    const Color(0x553B0612),
    dy: 2.8,
    sigma: 3.0,
  );
  canvas.drawPath(
    heartBezel,
    Paint()
      ..shader = goldGrad.createShader(const Rect.fromLTWH(24, 24, 52, 56)),
  );
  canvas.drawPath(
    heartBezel,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF5C3404),
  );

  // Inner ruby heart
  final rubyHeart = Path()
    ..moveTo(50, 74)
    ..cubicTo(28, 59, 27, 38, 37, 32)
    ..cubicTo(43, 28, 48, 33, 50, 37)
    ..cubicTo(52, 33, 57, 28, 63, 32)
    ..cubicTo(73, 38, 72, 59, 50, 74)
    ..close();

  canvas.drawPath(
    rubyHeart,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.25, -0.3),
        radius: 0.9,
        colors: [Color(0xFFFF7A9E), Color(0xFFD91448), Color(0xFF6B041E)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(const Rect.fromLTWH(28, 28, 44, 46)),
  );

  // Faceted ruby planes
  final table = Path()
    ..moveTo(50, 62)
    ..lineTo(38, 46)
    ..lineTo(43, 39)
    ..lineTo(50, 43)
    ..lineTo(57, 39)
    ..lineTo(62, 46)
    ..close();
  canvas.drawPath(
    table,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x88FFB3C6), Color(0x33FF1E56), Color(0x664A0014)],
      ).createShader(const Rect.fromLTWH(38, 39, 24, 23)),
  );
  canvas.drawPath(
    table,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0x88FFD6E0),
  );

  // Specular highlights
  canvas.drawOval(
    const Rect.fromLTWH(35, 34, 8, 4.5),
    Paint()..color = const Color(0xCCFFFFFF),
  );
  _drawSparkle(canvas, const Offset(39, 36), 3.4, Colors.white);
  _drawSparkle(canvas, const Offset(50, 22), 2.5, const Color(0xFFFFF2B2));
}

// ============================================================================
// 1: JEWELED ICE FOX
// ============================================================================
void _paintJeweledIceFox(Canvas canvas) {
  final iceBodyGrad = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8FAFF), Color(0xFF7AD7F0), Color(0xFF2176AE)],
  );
  final deepIceGrad = const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF9BE7FF), Color(0xFF1F5D99)],
  );

  // Curled tail
  final tail = Path()
    ..moveTo(56, 76)
    ..cubicTo(78, 76, 86, 56, 76, 40)
    ..cubicTo(70, 32, 62, 36, 62, 46)
    ..cubicTo(62, 56, 58, 64, 48, 68)
    ..close();

  _drawSoftShadow(canvas, tail, const Color(0x440D3B66), dy: 2.5, sigma: 2.6);
  canvas.drawPath(
    tail,
    Paint()
      ..shader = iceBodyGrad.createShader(const Rect.fromLTWH(48, 34, 36, 42)),
  );
  canvas.drawPath(
    tail,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFFE0F9FF),
  );

  // Seated body
  final body = Path()
    ..moveTo(32, 78)
    ..cubicTo(28, 62, 36, 48, 48, 48)
    ..cubicTo(58, 48, 64, 62, 58, 78)
    ..close();
  _drawSoftShadow(canvas, body, const Color(0x440D3B66), dy: 2.5, sigma: 2.4);
  canvas.drawPath(
    body,
    Paint()
      ..shader = deepIceGrad.createShader(const Rect.fromLTWH(28, 48, 34, 30)),
  );

  // Chest diamond facet
  final chest = Path()
    ..moveTo(45, 51)
    ..lineTo(52, 60)
    ..lineTo(45, 74)
    ..lineTo(38, 60)
    ..close();
  canvas.drawPath(
    chest,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0xFFB5F0FF)],
      ).createShader(const Rect.fromLTWH(38, 51, 14, 23)),
  );

  // Ears
  final leftEar = Path()
    ..moveTo(30, 34)
    ..lineTo(24, 15)
    ..lineTo(40, 26)
    ..close();
  final rightEar = Path()
    ..moveTo(48, 26)
    ..lineTo(60, 15)
    ..lineTo(56, 34)
    ..close();

  canvas.drawPath(
    leftEar,
    Paint()
      ..shader = deepIceGrad.createShader(const Rect.fromLTWH(24, 15, 16, 19)),
  );
  canvas.drawPath(
    rightEar,
    Paint()
      ..shader = deepIceGrad.createShader(const Rect.fromLTWH(48, 15, 12, 19)),
  );

  // Head
  final head = Path()
    ..moveTo(43, 52)
    ..lineTo(25, 38)
    ..lineTo(31, 26)
    ..lineTo(55, 26)
    ..lineTo(61, 38)
    ..close();
  _drawSoftShadow(canvas, head, const Color(0x440B2E52), dy: 2.0, sigma: 2.0);
  canvas.drawPath(
    head,
    Paint()
      ..shader = iceBodyGrad.createShader(const Rect.fromLTWH(25, 26, 36, 26)),
  );
  canvas.drawPath(
    head,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFFEAFBFF),
  );

  // Forehead sapphire gem
  final gem = Path()
    ..moveTo(43, 28)
    ..lineTo(47, 34)
    ..lineTo(43, 40)
    ..lineTo(39, 34)
    ..close();
  canvas.drawPath(
    gem,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9EFFFF), Color(0xFF0077CC)],
      ).createShader(const Rect.fromLTWH(39, 28, 8, 12)),
  );
  canvas.drawPath(
    gem,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = Colors.white,
  );

  // Eyes & nose
  canvas.drawCircle(
    const Offset(34, 37),
    1.8,
    Paint()..color = const Color(0xFF092340),
  );
  canvas.drawCircle(
    const Offset(52, 37),
    1.8,
    Paint()..color = const Color(0xFF092340),
  );
  canvas.drawCircle(
    const Offset(43, 49.5),
    1.9,
    Paint()..color = const Color(0xFF092340),
  );

  _drawSparkle(canvas, const Offset(73, 43), 3.2, Colors.white);
  _drawSparkle(canvas, const Offset(28, 22), 2.4, const Color(0xFFBDF5FF));
}

// ============================================================================
// 2: ORNATE GOLD COMPASS WITH GEMSTONE
// ============================================================================
void _paintOrnateGoldCompass(Canvas canvas) {
  final goldGrad = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF3B0), Color(0xFFD99B26), Color(0xFF7A4B08)],
  );

  // Top suspension ring
  canvas.drawCircle(
    const Offset(50, 15),
    6.5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..shader = goldGrad.createShader(const Rect.fromLTWH(43, 8, 14, 14)),
  );

  // Outer ornate bezel
  final bezelPath = Path()
    ..addOval(Rect.fromCircle(center: const Offset(50, 54), radius: 33));
  _drawSoftShadow(
    canvas,
    bezelPath,
    const Color(0x552B1902),
    dy: 3.0,
    sigma: 3.2,
  );

  canvas.drawCircle(
    const Offset(50, 54),
    33,
    Paint()
      ..shader = goldGrad.createShader(const Rect.fromLTWH(17, 21, 66, 66)),
  );
  canvas.drawCircle(
    const Offset(50, 54),
    33,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF543003),
  );

  // Inner dial
  canvas.drawCircle(
    const Offset(50, 54),
    26.5,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFF1F3B5C), Color(0xFF0C1A2B)],
      ).createShader(const Rect.fromLTWH(23.5, 27.5, 53, 53)),
  );
  canvas.drawCircle(
    const Offset(50, 54),
    26.5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFFFE58F),
  );

  // Cardinal ticks
  final tickPaint = Paint()
    ..color = const Color(0xFFFFE082)
    ..strokeWidth = 1.2
    ..strokeCap = StrokeCap.round;
  for (int i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    final r1 = (i % 2 == 0) ? 21.0 : 23.0;
    const r2 = 25.5;
    canvas.drawLine(
      Offset(50 + math.cos(a) * r1, 54 + math.sin(a) * r1),
      Offset(50 + math.cos(a) * r2, 54 + math.sin(a) * r2),
      tickPaint,
    );
  }

  // Compass rose star
  final northNeedle = Path()
    ..moveTo(50, 31)
    ..lineTo(55.5, 54)
    ..lineTo(44.5, 54)
    ..close();
  final southNeedle = Path()
    ..moveTo(50, 77)
    ..lineTo(55.5, 54)
    ..lineTo(44.5, 54)
    ..close();
  final eastWestNeedle = Path()
    ..moveTo(29, 54)
    ..lineTo(50, 49.5)
    ..lineTo(71, 54)
    ..lineTo(50, 58.5)
    ..close();

  canvas.drawPath(
    eastWestNeedle,
    Paint()
      ..shader = goldGrad.createShader(const Rect.fromLTWH(29, 49, 42, 10)),
  );
  canvas.drawPath(
    northNeedle,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF6B8B), Color(0xFFD61346)],
      ).createShader(const Rect.fromLTWH(44, 31, 12, 23)),
  );
  canvas.drawPath(
    southNeedle,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFE0E8F0), Color(0xFF7D93A8)],
      ).createShader(const Rect.fromLTWH(44, 54, 12, 23)),
  );

  // Center emerald gemstone
  canvas.drawCircle(
    const Offset(50, 54),
    7.2,
    Paint()
      ..shader = goldGrad.createShader(const Rect.fromLTWH(42, 46, 16, 16)),
  );
  canvas.drawCircle(
    const Offset(50, 54),
    5.4,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.3),
        colors: [Color(0xFF8CFFCB), Color(0xFF0FA968), Color(0xFF044D2E)],
      ).createShader(const Rect.fromLTWH(44.6, 48.6, 10.8, 10.8)),
  );
  _drawSparkle(canvas, const Offset(48, 52), 2.3, Colors.white);
}

// ============================================================================
// 3: LUMINOUS MOON BUTTERFLY
// ============================================================================
void _paintLuminousMoonButterfly(Canvas canvas) {
  final wingGrad = const RadialGradient(
    center: Alignment(0.0, -0.1),
    radius: 0.9,
    colors: [Color(0xFFE0D4FF), Color(0xFF8A5CF6), Color(0xFF321B73)],
    stops: [0.0, 0.55, 1.0],
  );
  final silverRim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = const Color(0xFFEAE2FF);

  for (final sign in [-1.0, 1.0]) {
    canvas.save();
    canvas.translate(50, 50);
    canvas.scale(sign, 1.0);
    canvas.translate(-50, -50);

    // Upper wing
    final upperWing = Path()
      ..moveTo(48, 46)
      ..cubicTo(34, 18, 12, 16, 10, 32)
      ..cubicTo(9, 44, 22, 52, 47, 51)
      ..close();

    // Lower wing
    final lowerWing = Path()
      ..moveTo(47, 52)
      ..cubicTo(24, 54, 14, 68, 22, 78)
      ..cubicTo(30, 86, 42, 74, 48, 60)
      ..close();

    _drawSoftShadow(
      canvas,
      upperWing,
      const Color(0x441B0A47),
      dy: 2.2,
      sigma: 2.5,
    );
    _drawSoftShadow(
      canvas,
      lowerWing,
      const Color(0x441B0A47),
      dy: 2.2,
      sigma: 2.5,
    );

    canvas.drawPath(
      upperWing,
      Paint()
        ..shader = wingGrad.createShader(const Rect.fromLTWH(10, 16, 38, 36)),
    );
    canvas.drawPath(
      lowerWing,
      Paint()
        ..shader = wingGrad.createShader(const Rect.fromLTWH(14, 52, 34, 34)),
    );
    canvas.drawPath(upperWing, silverRim);
    canvas.drawPath(lowerWing, silverRim);

    // Luminous cyan/gold wing spots
    canvas.drawCircle(
      const Offset(24, 34),
      4.2,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFF72F2EB), Color(0x0072F2EB)],
        ).createShader(const Rect.fromLTWH(19.8, 29.8, 8.4, 8.4)),
    );
    canvas.drawCircle(
      const Offset(28, 69),
      3.0,
      Paint()..color = const Color(0xCCFFE599),
    );
    canvas.restore();
  }

  // Body & antennae
  final body = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(47, 34, 6, 32),
        const Radius.circular(3),
      ),
    );
  canvas.drawPath(
    body,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF1B8), Color(0xFFD1A3FF), Color(0xFF4A258C)],
      ).createShader(const Rect.fromLTWH(47, 34, 6, 32)),
  );

  final antennae = Path()
    ..moveTo(49, 35)
    ..quadraticBezierTo(44, 22, 39, 20)
    ..moveTo(51, 35)
    ..quadraticBezierTo(56, 22, 61, 20);
  canvas.drawPath(
    antennae,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFF2C2),
  );

  // Moonstone thorax gem
  canvas.drawCircle(
    const Offset(50, 44),
    3.2,
    Paint()
      ..shader = const RadialGradient(colors: [Colors.white, Color(0xFF88F7FF)])
          .createShader(const Rect.fromLTWH(46.8, 40.8, 6.4, 6.4)),
  );
  _drawSparkle(canvas, const Offset(50, 26), 2.8, const Color(0xFFFFF6CC));
}

void _cutRuby(Canvas c) {
  const crown = [
    Offset(38, 43),
    Offset(45, 37),
    Offset(55, 37),
    Offset(62, 43),
    Offset(50, 59),
  ];
  const core = Offset(50, 46);
  const facets = [0x99fffbe0, 0x55fff7e7, 0x40ff8c9c, 0x8817003e, 0x44ff2246];
  for (var i = 0; i < crown.length; i++) {
    c.drawPath(
      Path()..addPolygon([core, crown[i], crown[(i + 1) % crown.length]], true),
      Paint()..color = Color(facets[i]),
    );
  }
  c.drawPath(
    Path()..addPolygon(crown, true),
    Paint()
      ..color = const Color(0xccfff0ba)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .56,
  );
  _drawSparkle(c, const Offset(43, 39), 3.45, const Color(0xfffffce3));
  for (final x in [31.0, 69.0]) {
    c.drawCircle(Offset(x, 44), 1.2, Paint()..color = const Color(0xffffe194));
  }
}
