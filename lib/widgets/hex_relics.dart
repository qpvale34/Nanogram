import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Paints one of 4 premium isometric Hekzagram collectibles on a 0..100 canvas.
/// Caller handles scaling and positioning.
void paintHexRelic(Canvas canvas, int index) {
  switch (index) {
    case 0:
      _paintHexFortress(canvas);
      _gildGates(canvas);
      break;
    case 1:
      _paintClockworkFalcon(canvas);
      break;
    case 2:
      _paintEmeraldPagoda(canvas);
      for (final (y, w) in [(21.0, 12.5), (32.0, 16.0), (44.0, 20.0)]) {
        for (final side in [-1.0, 1.0]) {
          final edge = Offset(50 + side * w, y + 9);
          canvas.drawPath(
            Path()
              ..moveTo(50, y)
              ..lineTo(edge.dx, edge.dy)
              ..lineTo(50, y + 15)
              ..close(),
            Paint()..color = Color(side < 0 ? 0x34ffffff : 0x39002032),
          );
          canvas.drawLine(
            edge,
            edge + const Offset(0, 4),
            Paint()
              ..color = const Color(0xffe8b55c)
              ..strokeWidth = .5,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: edge + const Offset(0, 5),
              width: 2.2,
              height: 3,
            ),
            Paint()..color = const Color(0xfffc9147),
          );
        }
      }
      for (final x in [42.0, 48.0, 54.0]) {
        final y = 73 - (x - 50).abs() * .48;
        canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + 2, y + 11)
            ..lineTo(x + 4, y)
            ..close(),
          Paint()..color = const Color(0x764fdcb9),
        );
      }
      break;
    case 3:
      _paintCelestialObservatory(canvas);
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7
        ..color = const Color(0xffdcaf5d);
      for (final y in [52.0, 61.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(29, y)
            ..quadraticBezierTo(50, y + 7, 71, y),
          line,
        );
      }
      for (var x = 34.0; x <= 66; x += 8) {
        final y = 57.5 - (x - 50) * (x - 50) / 100;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y), width: 3, height: 5),
            const Radius.circular(1.5),
          ),
          Paint()..color = const Color(0xffffdf8d),
        );
      }

      break;
    default:
      _paintHexFortress(canvas);
      _gildGates(canvas);
      break;
  }
}

// ---------------------------------------------------------------------------
// Shared helpers
// ---------------------------------------------------------------------------

Path _poly(List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length; i++) {
    p.lineTo(pts[i].dx, pts[i].dy);
  }
  return p..close();
}

void _drawGlow(
  Canvas canvas,
  Offset center,
  double radius,
  Color color, [
  double alpha = 0.55,
]) {
  final paint = Paint()
    ..shader = RadialGradient(
      colors: [
        color.withValues(alpha: alpha),
        color.withValues(alpha: alpha * 0.35),
        color.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.45, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: radius));
  canvas.drawCircle(center, radius, paint);
}

void _drawGlint(
  Canvas canvas,
  Offset c,
  double r, {
  Color color = Colors.white,
  double alpha = 0.9,
}) {
  final p = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx + r * 0.14, c.dy - r * 0.14, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx + r * 0.14, c.dy + r * 0.14, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx - r * 0.14, c.dy + r * 0.14, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx - r * 0.14, c.dy - r * 0.14, c.dx, c.dy - r)
    ..close();
  canvas.drawPath(p, Paint()..color = color.withValues(alpha: alpha));
}

// ---------------------------------------------------------------------------
// 0: Hexagonal Fortress Emblem — gold-trimmed with turquoise glowing crystal gates
// ---------------------------------------------------------------------------

void _paintHexFortress(Canvas canvas) {
  // Soft ambient shadow
  canvas.drawOval(
    const Rect.fromLTWH(16, 77, 68, 14),
    Paint()
      ..color = const Color(0x5508121A)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  // Isometric hexagonal plinth (top, front-left, front-right)
  final topHex = _poly(const [
    Offset(50, 26),
    Offset(80, 41),
    Offset(80, 61),
    Offset(50, 76),
    Offset(20, 61),
    Offset(20, 41),
  ]);

  // Outer gold bevel rim
  final rimOuter = _poly(const [
    Offset(50, 23),
    Offset(83, 39.5),
    Offset(83, 62.5),
    Offset(50, 79),
    Offset(17, 62.5),
    Offset(17, 39.5),
  ]);

  // Plinth vertical skirt (left & right)
  final leftSkirt = _poly(const [
    Offset(17, 62.5),
    Offset(50, 79),
    Offset(50, 86),
    Offset(17, 69.5),
  ]);
  final rightSkirt = _poly(const [
    Offset(50, 79),
    Offset(83, 62.5),
    Offset(83, 69.5),
    Offset(50, 86),
  ]);

  canvas.drawPath(
    leftSkirt,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7A5A22), Color(0xFF47310D)],
      ).createShader(const Rect.fromLTWH(17, 62, 33, 24)),
  );
  canvas.drawPath(
    rightSkirt,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF9C762F), Color(0xFF5A3F14)],
      ).createShader(const Rect.fromLTWH(50, 62, 33, 24)),
  );

  // Gold rim fill
  canvas.drawPath(
    rimOuter,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFE599), Color(0xFFD6A23E), Color(0xFF8C621B)],
      ).createShader(const Rect.fromLTWH(17, 23, 66, 56)),
  );

  // Dark slate inner courtyard
  canvas.drawPath(
    topHex,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E2D3D), Color(0xFF101923)],
      ).createShader(const Rect.fromLTWH(20, 26, 60, 50)),
  );

  // Fortress walls (isometric hexagonal keep)
  final keepLeft = _poly(const [
    Offset(28, 39),
    Offset(50, 50),
    Offset(50, 71),
    Offset(28, 60),
  ]);
  final keepRight = _poly(const [
    Offset(50, 50),
    Offset(72, 39),
    Offset(72, 60),
    Offset(50, 71),
  ]);
  final keepTop = _poly(const [
    Offset(50, 28),
    Offset(72, 39),
    Offset(50, 50),
    Offset(28, 39),
  ]);

  canvas.drawPath(
    keepLeft,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF344B63), Color(0xFF1C2A38)],
      ).createShader(const Rect.fromLTWH(28, 39, 22, 32)),
  );
  canvas.drawPath(
    keepRight,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF476380), Color(0xFF233445)],
      ).createShader(const Rect.fromLTWH(50, 39, 22, 32)),
  );
  canvas.drawPath(
    keepTop,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF537291), Color(0xFF2D4157)],
      ).createShader(const Rect.fromLTWH(28, 28, 44, 22)),
  );

  // Gold battlement trim along keep roof
  final trimPaint = Paint()
    ..color = const Color(0xFFE8BC58)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(keepTop, trimPaint);

  // Corner turrets (back, left, right, front)
  void drawTurret(double cx, double cy, double h) {
    final body = Rect.fromLTWH(cx - 3.6, cy - h, 7.2, h);
    canvas.drawRect(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: const [Color(0xFF587796), Color(0xFF223344)],
        ).createShader(body),
    );
    final cap = _poly([
      Offset(cx, cy - h - 4.5),
      Offset(cx + 4.4, cy - h),
      Offset(cx - 4.4, cy - h),
    ]);
    canvas.drawPath(
      cap,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE599), Color(0xFFB58024)],
        ).createShader(Rect.fromLTWH(cx - 4.4, cy - h - 4.5, 8.8, 4.5)),
    );
  }

  drawTurret(50, 29, 9);
  drawTurret(28, 41, 10);
  drawTurret(72, 41, 10);
  drawTurret(50, 52, 11);

  // Glowing turquoise crystal gates (front-left & front-right)
  _drawGlow(canvas, const Offset(39, 57), 11, const Color(0xFF2EF2E0), 0.5);
  _drawGlow(canvas, const Offset(61, 57), 11, const Color(0xFF2EF2E0), 0.5);

  final gateLeft = _poly(const [
    Offset(35.5, 52),
    Offset(42.5, 55.5),
    Offset(42.5, 65),
    Offset(35.5, 61.5),
  ]);
  final gateRight = _poly(const [
    Offset(57.5, 55.5),
    Offset(64.5, 52),
    Offset(64.5, 61.5),
    Offset(57.5, 65),
  ]);

  final crystalPaint = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFA8FFF6), Color(0xFF1CE0CC), Color(0xFF0A857C)],
    ).createShader(const Rect.fromLTWH(35, 52, 30, 14));

  canvas.drawPath(gateLeft, crystalPaint);
  canvas.drawPath(gateRight, crystalPaint);

  final gateFrame = Paint()
    ..color = const Color(0xFFFFD875)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  canvas.drawPath(gateLeft, gateFrame);
  canvas.drawPath(gateRight, gateFrame);

  // Central crystal spire
  _drawGlow(canvas, const Offset(50, 35), 10, const Color(0xFF36F5E3), 0.45);
  final spire = _poly(const [
    Offset(50, 18),
    Offset(54, 34),
    Offset(50, 39),
    Offset(46, 34),
  ]);
  canvas.drawPath(
    spire,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD6FFFA), Color(0xFF22E5D2), Color(0xFF0B7A72)],
      ).createShader(const Rect.fromLTWH(46, 18, 8, 21)),
  );

  // Metallic glints
  _drawGlint(canvas, const Offset(50, 18), 3.6);
  _drawGlint(canvas, const Offset(20, 41), 2.5);
  _drawGlint(canvas, const Offset(80, 41), 2.5);
}

// ---------------------------------------------------------------------------
// 1: Cute Steampunk Brass Clockwork Falcon with teal eyes
// ---------------------------------------------------------------------------

void _paintClockworkFalcon(Canvas canvas) {
  // Ground shadow
  canvas.drawOval(
    const Rect.fromLTWH(24, 80, 52, 11),
    Paint()
      ..color = const Color(0x4D0D0A06)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  // Tail feathers (layered brass plates)
  for (var i = 0; i < 3; i++) {
    final dx = (i - 1) * 5.0;
    final tail = _poly([
      Offset(46 + dx, 66),
      Offset(54 + dx, 66),
      Offset(52 + dx * 1.3, 82),
      Offset(48 + dx * 1.3, 82),
    ]);
    canvas.drawPath(
      tail,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB88332), Color(0xFF6B4712)],
        ).createShader(const Rect.fromLTWH(40, 66, 20, 16)),
    );
  }

  // Left & right folded mechanical wings
  void drawWing(bool isLeft) {
    final s = isLeft ? -1.0 : 1.0;
    final wing = Path()
      ..moveTo(50 + s * 11, 39)
      ..quadraticBezierTo(50 + s * 31, 42, 50 + s * 28, 63)
      ..quadraticBezierTo(50 + s * 21, 71, 50 + s * 12, 66)
      ..close();
    canvas.drawPath(
      wing,
      Paint()
        ..shader = LinearGradient(
          begin: isLeft ? Alignment.topLeft : Alignment.topRight,
          end: Alignment.bottomCenter,
          colors: const [
            Color(0xFFF3C669),
            Color(0xFFC58A2C),
            Color(0xFF704912),
          ],
        ).createShader(const Rect.fromLTWH(20, 38, 60, 34)),
    );
    // Wing feather ribs
    final ribPaint = Paint()
      ..color = const Color(0xFF5A390C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawLine(Offset(50 + s * 14, 48), Offset(50 + s * 25, 53), ribPaint);
    canvas.drawLine(Offset(50 + s * 14, 56), Offset(50 + s * 24, 61), ribPaint);
  }

  drawWing(true);
  drawWing(false);

  // Plump clockwork body
  final bodyRect = const Rect.fromLTWH(32, 36, 36, 36);
  canvas.drawOval(
    bodyRect,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.25, -0.3),
        radius: 0.85,
        colors: [Color(0xFFFFE6A3), Color(0xFFD69E3B), Color(0xFF7E5216)],
      ).createShader(bodyRect),
  );

  // Chest clockwork gear plate
  canvas.drawCircle(
    const Offset(50, 56),
    10.5,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8C5D1B), Color(0xFF4F310A)],
      ).createShader(const Rect.fromLTWH(39, 45, 22, 22)),
  );
  // Gear teeth
  final gearPaint = Paint()..color = const Color(0xFFFFD87D);
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    canvas.drawCircle(
      Offset(50 + math.cos(a) * 8.2, 56 + math.sin(a) * 8.2),
      1.6,
      gearPaint,
    );
  }
  canvas.drawCircle(
    const Offset(50, 56),
    4.5,
    Paint()..color = const Color(0xFF20DFCC),
  );
  _drawGlow(canvas, const Offset(50, 56), 7, const Color(0xFF20DFCC), 0.45);

  // Cute round head
  final headRect = const Rect.fromLTWH(33, 18, 34, 27);
  canvas.drawOval(
    headRect,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.2, -0.35),
        radius: 0.85,
        colors: [Color(0xFFFFEAA8), Color(0xFFD99F3A), Color(0xFF855615)],
      ).createShader(headRect),
  );

  // Ear tufts (brass plumes)
  final leftTuft = _poly(const [
    Offset(36, 23),
    Offset(29, 14),
    Offset(40, 19),
  ]);
  final rightTuft = _poly(const [
    Offset(64, 23),
    Offset(71, 14),
    Offset(60, 19),
  ]);
  final tuftPaint = Paint()..color = const Color(0xFFE6B14C);
  canvas.drawPath(leftTuft, tuftPaint);
  canvas.drawPath(rightTuft, tuftPaint);

  // Goggle-rimmed glowing teal eyes
  void drawEye(Offset c) {
    canvas.drawCircle(c, 5.8, Paint()..color = const Color(0xFF6B4612));
    canvas.drawCircle(c, 4.7, Paint()..color = const Color(0xFF142229));
    _drawGlow(canvas, c, 6.5, const Color(0xFF28F0DC), 0.55);
    canvas.drawCircle(c, 3.6, Paint()..color = const Color(0xFF28F0DC));
    canvas.drawCircle(
      Offset(c.dx - 1.1, c.dy - 1.1),
      1.3,
      Paint()..color = Colors.white,
    );
  }

  drawEye(const Offset(42, 31));
  drawEye(const Offset(58, 31));

  // Brass beak
  final beak = _poly(const [Offset(47, 34), Offset(53, 34), Offset(50, 41)]);
  canvas.drawPath(
    beak,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE599), Color(0xFFA6731E)],
      ).createShader(const Rect.fromLTWH(47, 34, 6, 7)),
  );

  // Talons
  final talonPaint = Paint()
    ..color = const Color(0xFFB8842E)
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(const Offset(43, 71), const Offset(41, 78), talonPaint);
  canvas.drawLine(const Offset(57, 71), const Offset(59, 78), talonPaint);

  _drawGlint(canvas, const Offset(43, 21), 3.0);
  _drawGlint(canvas, const Offset(63, 47), 2.4);
}

// ---------------------------------------------------------------------------
// 2: Miniature Japanese Emerald-Roof Pagoda on floating rocky island
// ---------------------------------------------------------------------------

void _paintEmeraldPagoda(Canvas canvas) {
  // Floating shadow below island
  canvas.drawOval(
    const Rect.fromLTWH(28, 84, 44, 9),
    Paint()
      ..color = const Color(0x44091512)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  // Floating rocky island base (faceted isometric stone)
  final rockLeft = _poly(const [
    Offset(20, 62),
    Offset(50, 74),
    Offset(50, 86),
    Offset(31, 77),
  ]);
  final rockRight = _poly(const [
    Offset(50, 74),
    Offset(80, 62),
    Offset(69, 77),
    Offset(50, 86),
  ]);
  final mossTop = _poly(const [
    Offset(50, 51),
    Offset(80, 62),
    Offset(50, 74),
    Offset(20, 62),
  ]);

  canvas.drawPath(
    rockLeft,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF5D6B73), Color(0xFF2D353B)],
      ).createShader(const Rect.fromLTWH(20, 62, 30, 24)),
  );
  canvas.drawPath(
    rockRight,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF73848E), Color(0xFF3A444B)],
      ).createShader(const Rect.fromLTWH(50, 62, 30, 24)),
  );
  canvas.drawPath(
    mossTop,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF53A868), Color(0xFF2D6B43)],
      ).createShader(const Rect.fromLTWH(20, 51, 60, 23)),
  );

  // Helper to draw a pagoda tier
  void drawTier(double yBase, double halfW, double wallH, double roofW) {
    // Timber & shoji walls
    final wLeft = _poly([
      Offset(50 - halfW, yBase - wallH),
      Offset(50, yBase - wallH + halfW * 0.42),
      Offset(50, yBase + halfW * 0.42),
      Offset(50 - halfW, yBase),
    ]);
    final wRight = _poly([
      Offset(50, yBase - wallH + halfW * 0.42),
      Offset(50 + halfW, yBase - wallH),
      Offset(50 + halfW, yBase),
      Offset(50, yBase + halfW * 0.42),
    ]);

    canvas.drawPath(wLeft, Paint()..color = const Color(0xFFD9C5A0));
    canvas.drawPath(wRight, Paint()..color = const Color(0xFFF2E3C4));

    // Curved emerald roof
    final roof = Path()
      ..moveTo(50, yBase - wallH - 7)
      ..quadraticBezierTo(
        50 + roofW * 0.6,
        yBase - wallH - 2,
        50 + roofW,
        yBase - wallH + 2,
      )
      ..lineTo(50, yBase - wallH + roofW * 0.44 + 2)
      ..lineTo(50 - roofW, yBase - wallH + 2)
      ..quadraticBezierTo(
        50 - roofW * 0.6,
        yBase - wallH - 2,
        50,
        yBase - wallH - 7,
      )
      ..close();

    canvas.drawPath(
      roof,
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF56E39F), Color(0xFF1A9E66), Color(0xFF0D5C3B)],
            ).createShader(
              Rect.fromLTWH(50 - roofW, yBase - wallH - 7, roofW * 2, 18),
            ),
    );

    // Gold eave trim
    canvas.drawLine(
      Offset(50 - roofW, yBase - wallH + 2),
      Offset(50, yBase - wallH + roofW * 0.44 + 2),
      Paint()
        ..color = const Color(0xFFEBC05E)
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      Offset(50 + roofW, yBase - wallH + 2),
      Offset(50, yBase - wallH + roofW * 0.44 + 2),
      Paint()
        ..color = const Color(0xFFFFDA7D)
        ..strokeWidth = 1.2,
    );
  }

  // Three pagoda tiers
  drawTier(61, 13, 9, 20);
  drawTier(47, 10, 8, 16);
  drawTier(35, 7.5, 7, 12.5);

  // Gold finial spire
  canvas.drawLine(
    const Offset(50, 21),
    const Offset(50, 12),
    Paint()
      ..color = const Color(0xFFFFDC73)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawCircle(
    const Offset(50, 11.5),
    2.2,
    Paint()..color = const Color(0xFFFFEEAA),
  );

  // Warm lantern glow at entrance
  _drawGlow(canvas, const Offset(50, 61), 6, const Color(0xFFFFC954), 0.5);
  _drawGlint(canvas, const Offset(50, 11.5), 3.0);
  _drawGlint(canvas, const Offset(34, 41), 2.2);
}

// ---------------------------------------------------------------------------
// 3: Glistening Celestial Observatory Dome with brass telescope
// ---------------------------------------------------------------------------

void _paintCelestialObservatory(Canvas canvas) {
  // Soft shadow
  canvas.drawOval(
    const Rect.fromLTWH(20, 79, 60, 12),
    Paint()
      ..color = const Color(0x4D090E1C)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  // Isometric octagonal stone base
  final baseLeft = _poly(const [
    Offset(22, 62),
    Offset(50, 76),
    Offset(50, 84),
    Offset(22, 70),
  ]);
  final baseRight = _poly(const [
    Offset(50, 76),
    Offset(78, 62),
    Offset(78, 70),
    Offset(50, 84),
  ]);
  final baseTop = _poly(const [
    Offset(50, 48),
    Offset(78, 62),
    Offset(50, 76),
    Offset(22, 62),
  ]);

  canvas.drawPath(baseLeft, Paint()..color = const Color(0xFF2B394F));
  canvas.drawPath(baseRight, Paint()..color = const Color(0xFF3E5270));
  canvas.drawPath(
    baseTop,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF536B8F), Color(0xFF2E3F59)],
      ).createShader(const Rect.fromLTWH(22, 48, 56, 28)),
  );

  // Cylindrical drum
  final drumRect = const Rect.fromLTWH(29, 44, 42, 20);
  canvas.drawRRect(
    RRect.fromRectAndRadius(drumRect, const Radius.circular(6)),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFF28374E), Color(0xFF4B648A), Color(0xFF243247)],
      ).createShader(drumRect),
  );

  // Glistening celestial dome
  final domeRect = const Rect.fromLTWH(28, 21, 44, 42);
  canvas.drawArc(
    domeRect,
    math.pi,
    math.pi,
    true,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        radius: 0.9,
        colors: [Color(0xFF8BE8FF), Color(0xFF2D6BB3), Color(0xFF14284B)],
      ).createShader(domeRect),
  );

  // Gold meridian ribs on dome
  final ribPaint = Paint()
    ..color = const Color(0xFFEBC05E)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  canvas.drawArc(
    const Rect.fromLTWH(28, 37, 44, 10),
    0,
    math.pi,
    false,
    ribPaint,
  );
  canvas.drawArc(
    const Rect.fromLTWH(40, 21, 20, 42),
    math.pi,
    math.pi,
    false,
    ribPaint,
  );

  // Brass telescope emerging from dome slit
  canvas.save();
  canvas.translate(55, 31);
  canvas.rotate(-0.55);
  final tube = RRect.fromRectAndRadius(
    const Rect.fromLTWH(0, -3.5, 24, 7),
    const Radius.circular(2),
  );
  canvas.drawRRect(
    tube,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE79E), Color(0xFFC48B29), Color(0xFF6E4A10)],
      ).createShader(const Rect.fromLTWH(0, -3.5, 24, 7)),
  );
  // Lens glint
  canvas.drawCircle(
    const Offset(24, 0),
    3.6,
    Paint()..color = const Color(0xFF7AF5FF),
  );
  canvas.restore();

  // Starfield glints
  _drawGlow(canvas, const Offset(76, 20), 8, const Color(0xFF7AF5FF), 0.45);
  _drawGlint(canvas, const Offset(76, 20), 3.4);
  _drawGlint(canvas, const Offset(39, 28), 2.8);
  _drawGlint(canvas, const Offset(23, 27), 2.2, color: const Color(0xFFFFE699));
}

void _gildGates(Canvas c) {
  final gold = Paint()
    ..color = const Color(0xffffcc71)
    ..strokeWidth = .56
    ..style = PaintingStyle.stroke;
  c.drawPath(
    Path()
      ..moveTo(50, 18)
      ..lineTo(50, 39)
      ..lineTo(46, 34)
      ..close(),
    Paint()..color = const Color(0x7dfff8c2),
  );
  for (final side in [-1.0, 1.0]) {
    c.save();
    c.translate(50, 0);
    c.scale(side, 1);
    c.drawPath(
      Path()
        ..moveTo(0, 73)
        ..lineTo(0, 51)
        ..lineTo(22, 40)
        ..lineTo(22, 48)
        ..lineTo(0, 59)
        ..close(),
      Paint()..color = const Color(0x282ee7dc),
    );
    for (final x in [3.0, 19.0, 27.0]) {
      final y = 74 - x * .51;
      c.drawLine(Offset(x, y), Offset(x, y - 18), gold);
      c.drawCircle(
        Offset(x, y - 18),
        .85,
        Paint()..color = const Color(0xfffbe8b1),
      );
    }
    c.drawLine(const Offset(0, 80), const Offset(32, 64), gold);
    c.drawLine(const Offset(0, 82), const Offset(32, 66), gold);
    c.drawPath(
      Path()
        ..moveTo(0, 47)
        ..lineTo(4, 51)
        ..lineTo(0, 55)
        ..close(),
      Paint()..color = Color(side < 0 ? 0xffffe8a3 : 0xffcd7e35),
    );
    c.restore();
  }
}
