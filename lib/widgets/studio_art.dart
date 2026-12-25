import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../services/studio_shop.dart';

/// Lightweight static [CustomPainter] rendering low-contrast edge artwork
/// for each [Studio] theme at both full-board and small-card sizes.
class StudioArt extends CustomPainter {
  const StudioArt(this.studio);

  final Studio studio;

  @override
  void paint(Canvas canvas, Size size) {
    if (studio == Studio.classic || size.isEmpty) return;

    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);

    switch (studio) {
      case Studio.classic:
        break;
      case Studio.aurora:
        _paintAurora(canvas, size);
      case Studio.sunset:
        _paintSunset(canvas, size);
      case Studio.cosmos:
        _paintCosmos(canvas, size);
      case Studio.reef:
        _paintReef(canvas, size);
      case Studio.forest:
        _paintForest(canvas, size);
      case Studio.volcano:
        _paintVolcano(canvas, size);
      default:
        break;
    }

    canvas.restore();
  }

  void _paintAurora(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Deep navy sky wash
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(w * 0.5, 0),
          Offset(w * 0.5, h),
          const [Color(0xFF070D19), Color(0xFF0B1526), Color(0xFF08111E)],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Subtle upper-edge jade glow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.52, h * 0.12),
        width: w * 1.1,
        height: h * 0.45,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * 0.52, h * 0.12),
          w * 0.55,
          const [Color(0x2426C69C), Color(0x0A159987), Color(0x00070D19)],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Luminous jade northern lights ribbons
    final ribbonBack = Path()
      ..moveTo(-w * 0.05, h * 0.22)
      ..cubicTo(w * 0.18, h * 0.06, w * 0.42, h * 0.28, w * 0.68, h * 0.11)
      ..cubicTo(w * 0.84, h * 0.01, w * 0.96, h * 0.12, w * 1.05, h * 0.06)
      ..lineTo(w * 1.05, h * 0.24)
      ..cubicTo(w * 0.92, h * 0.28, w * 0.80, h * 0.18, w * 0.64, h * 0.28)
      ..cubicTo(w * 0.38, h * 0.42, w * 0.18, h * 0.22, -w * 0.05, h * 0.34)
      ..close();

    canvas.drawPath(
      ribbonBack,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, h * 0.04),
          Offset(w, h * 0.36),
          const [Color(0x1818B890), Color(0x2834E5B8), Color(0x141A9A8A)],
          const [0.0, 0.5, 1.0],
        ),
    );

    final ribbonFront = Path()
      ..moveTo(-w * 0.05, h * 0.14)
      ..cubicTo(w * 0.22, h * 0.24, w * 0.46, h * 0.03, w * 0.74, h * 0.18)
      ..cubicTo(w * 0.88, h * 0.25, w * 0.98, h * 0.15, w * 1.05, h * 0.19)
      ..lineTo(w * 1.05, h * 0.29)
      ..cubicTo(w * 0.95, h * 0.26, w * 0.84, h * 0.34, w * 0.70, h * 0.26)
      ..cubicTo(w * 0.44, h * 0.12, w * 0.22, h * 0.32, -w * 0.05, h * 0.22)
      ..close();

    canvas.drawPath(
      ribbonFront,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, h * 0.08),
          Offset(w, h * 0.32),
          const [Color(0x102EE8BA), Color(0x264AF2C5), Color(0x1219A98C)],
          const [0.0, 0.52, 1.0],
        ),
    );

    // Distant mountain range
    final farPeaks = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.74)
      ..lineTo(w * 0.14, h * 0.62)
      ..lineTo(w * 0.29, h * 0.71)
      ..lineTo(w * 0.47, h * 0.56)
      ..lineTo(w * 0.66, h * 0.69)
      ..lineTo(w * 0.83, h * 0.58)
      ..lineTo(w, h * 0.68)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(farPeaks, Paint()..color = const Color(0xFF0D1A2D));

    // Foreground layered mountain peaks
    final nearPeaks = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.84)
      ..lineTo(w * 0.18, h * 0.72)
      ..lineTo(w * 0.34, h * 0.83)
      ..lineTo(w * 0.55, h * 0.70)
      ..lineTo(w * 0.74, h * 0.82)
      ..lineTo(w * 0.91, h * 0.73)
      ..lineTo(w, h * 0.80)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(nearPeaks, Paint()..color = const Color(0xFF091221));
  }

  void _paintSunset(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final sunCenter = Offset(w * 0.18, h * 0.54);
    final sunRadius = math.min(w, h) * 0.13;

    // Deep navy to muted plum-slate sky
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(w * 0.2, 0),
          Offset(w * 0.8, h * 0.75),
          const [Color(0xFF080E1C), Color(0xFF14182B), Color(0xFF1E1A2B)],
          const [0.0, 0.58, 1.0],
        ),
    );

    // Warm atmospheric halo around the left sun
    canvas.drawCircle(
      sunCenter,
      sunRadius * 3.4,
      Paint()
        ..shader = ui.Gradient.radial(
          sunCenter,
          sunRadius * 3.4,
          const [Color(0x30F28D5C), Color(0x14D96A52), Color(0x00080E1C)],
          const [0.0, 0.45, 1.0],
        ),
    );

    // Coral-golden sun disc
    canvas.drawCircle(
      sunCenter,
      sunRadius,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(sunCenter.dx, sunCenter.dy - sunRadius),
          Offset(sunCenter.dx, sunCenter.dy + sunRadius),
          const [Color(0x66F5B971), Color(0x5CE06D58)],
        ),
    );

    // Distant warm-tinted mountain silhouette
    final farRidge = Path()
      ..moveTo(0, h * 0.68)
      ..lineTo(0, h * 0.61)
      ..lineTo(w * 0.16, h * 0.56)
      ..lineTo(w * 0.35, h * 0.63)
      ..lineTo(w * 0.58, h * 0.52)
      ..lineTo(w * 0.79, h * 0.60)
      ..lineTo(w, h * 0.54)
      ..lineTo(w, h * 0.68)
      ..close();

    canvas.drawPath(farRidge, Paint()..color = const Color(0xFF1B192A));

    // Near mountain silhouette
    final nearRidge = Path()
      ..moveTo(0, h * 0.68)
      ..lineTo(0, h * 0.65)
      ..lineTo(w * 0.24, h * 0.61)
      ..lineTo(w * 0.44, h * 0.66)
      ..lineTo(w * 0.69, h * 0.58)
      ..lineTo(w * 0.88, h * 0.64)
      ..lineTo(w, h * 0.61)
      ..lineTo(w, h * 0.68)
      ..close();

    canvas.drawPath(nearRidge, Paint()..color = const Color(0xFF121423));

    // Water plane at bottom
    final waterRect = Rect.fromLTWH(0, h * 0.68, w, h * 0.32);
    canvas.drawRect(
      waterRect,
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, h * 0.68), Offset(0, h), const [
          Color(0xFF0D1424),
          Color(0xFF070C17),
        ]),
    );

    // Soft coral-gold water reflection bands beneath sun
    final reflectionPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 6; i++) {
      final t = i / 5.0;
      final y = h * (0.71 + t * 0.22);
      final bandWidth = sunRadius * (1.7 - t * 0.95);
      final bandHeight = math.max(1.2, h * (0.014 - t * 0.008));
      final alpha = (0x38 - (t * 0x24).round()).clamp(0x10, 0x38);
      reflectionPaint.color = Color.fromARGB(alpha, 240, 146, 102);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(sunCenter.dx, y),
            width: bandWidth,
            height: bandHeight,
          ),
          Radius.circular(bandHeight * 0.5),
        ),
        reflectionPaint,
      );
    }
  }

  void _paintCosmos(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Deep space navy background
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(w, h),
          const [Color(0xFF060B16), Color(0xFF0B1224), Color(0xFF0E1329)],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Tiny scattered stars
    const stars = <Offset>[
      Offset(0.08, 0.14),
      Offset(0.16, 0.34),
      Offset(0.24, 0.10),
      Offset(0.32, 0.24),
      Offset(0.41, 0.08),
      Offset(0.52, 0.19),
      Offset(0.61, 0.09),
      Offset(0.11, 0.62),
      Offset(0.21, 0.78),
      Offset(0.35, 0.88),
      Offset(0.49, 0.76),
      Offset(0.66, 0.85),
      Offset(0.82, 0.72),
      Offset(0.91, 0.88),
      Offset(0.93, 0.52),
      Offset(0.07, 0.89),
    ];

    final starPaint = Paint()..style = PaintingStyle.fill;
    final baseRadius = math.max(0.8, math.min(w, h) * 0.0045);
    for (var i = 0; i < stars.length; i++) {
      final p = stars[i];
      final radius = i.isEven ? baseRadius : baseRadius * 0.65;
      starPaint.color = i % 3 == 0
          ? const Color(0x48D8CCFF)
          : const Color(0x33A8B8E8);
      canvas.drawCircle(Offset(w * p.dx, h * p.dy), radius, starPaint);
    }

    // Planet geometry at upper right
    final planetCenter = Offset(w * 0.82, h * 0.20);
    final planetRadius = math.min(w, h) * 0.115;

    // Violet ambient glow
    canvas.drawCircle(
      planetCenter,
      planetRadius * 2.5,
      Paint()
        ..shader = ui.Gradient.radial(
          planetCenter,
          planetRadius * 2.5,
          const [Color(0x338B5CF6), Color(0x126D28D9), Color(0x00060B16)],
          const [0.0, 0.5, 1.0],
        ),
    );

    // Back half of ring
    canvas.save();
    canvas.translate(planetCenter.dx, planetCenter.dy);
    canvas.rotate(-0.36);

    final ringRect = Rect.fromCenter(
      center: Offset.zero,
      width: planetRadius * 3.1,
      height: planetRadius * 0.78,
    );

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, planetRadius * 0.16)
      ..color = const Color(0x36B794F4);

    canvas.drawArc(ringRect, math.pi, math.pi, false, ringPaint);
    canvas.restore();

    // Planet body
    canvas.drawCircle(
      planetCenter,
      planetRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(
            planetCenter.dx - planetRadius * 0.35,
            planetCenter.dy - planetRadius * 0.35,
          ),
          planetRadius * 1.45,
          const [Color(0x709F7AEA), Color(0x4D553C9A), Color(0x3D1E1B4B)],
          const [0.0, 0.58, 1.0],
        ),
    );

    // Front half of ring
    canvas.save();
    canvas.translate(planetCenter.dx, planetCenter.dy);
    canvas.rotate(-0.36);
    canvas.drawArc(
      ringRect,
      0,
      math.pi,
      false,
      ringPaint..color = const Color(0x52C4B5FD),
    );
    canvas.restore();
  }

  void _paintReef(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Deep abyssal ocean gradient
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(w * 0.5, 0),
          Offset(w * 0.5, h),
          const [Color(0xFF041220), Color(0xFF071C30), Color(0xFF051322)],
          const [0.0, 0.52, 1.0],
        ),
    );

    // Subtle surface water glow at top edge
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.34, h * 0.04),
        width: w * 0.95,
        height: h * 0.28,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * 0.34, h * 0.04),
          w * 0.48,
          const [Color(0x2238BDF8), Color(0x0B0284C7), Color(0x00041220)],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Diagonal underwater blue light shafts
    void drawShaft(
      double topX1,
      double topX2,
      double botX1,
      double botX2,
      int topAlpha,
    ) {
      final shaft = Path()
        ..moveTo(w * topX1, 0)
        ..lineTo(w * topX2, 0)
        ..lineTo(w * botX2, h * 0.82)
        ..lineTo(w * botX1, h * 0.82)
        ..close();

      canvas.drawPath(
        shaft,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(w * ((topX1 + topX2) * 0.5), 0),
            Offset(w * ((botX1 + botX2) * 0.5), h * 0.82),
            [
              Color.fromARGB(topAlpha, 56, 189, 248),
              Color.fromARGB((topAlpha * 0.35).round(), 14, 165, 233),
              const Color(0x00041220),
            ],
            const [0.0, 0.45, 1.0],
          ),
      );
    }

    drawShaft(0.08, 0.20, 0.24, 0.40, 0x1C);
    drawShaft(0.28, 0.38, 0.46, 0.60, 0x16);
    drawShaft(0.54, 0.62, 0.72, 0.84, 0x12);

    // Distant reef ridge
    final farReef = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.78)
      ..cubicTo(w * 0.12, h * 0.71, w * 0.22, h * 0.79, w * 0.36, h * 0.74)
      ..cubicTo(w * 0.50, h * 0.69, w * 0.64, h * 0.78, w * 0.78, h * 0.72)
      ..cubicTo(w * 0.89, h * 0.68, w * 0.95, h * 0.75, w, h * 0.73)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(farReef, Paint()..color = const Color(0xFF0A2438));

    // Near coral silhouettes along bottom edge
    final nearCoral = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.84)
      ..lineTo(w * 0.06, h * 0.76)
      ..lineTo(w * 0.10, h * 0.83)
      ..lineTo(w * 0.15, h * 0.73)
      ..lineTo(w * 0.19, h * 0.85)
      ..cubicTo(w * 0.30, h * 0.88, w * 0.45, h * 0.86, w * 0.62, h * 0.87)
      ..lineTo(w * 0.72, h * 0.78)
      ..lineTo(w * 0.77, h * 0.84)
      ..lineTo(w * 0.83, h * 0.72)
      ..lineTo(w * 0.88, h * 0.82)
      ..lineTo(w * 0.94, h * 0.77)
      ..lineTo(w, h * 0.83)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(nearCoral, Paint()..color = const Color(0xFF061726));

    // Subtle coral & bioluminescent accents
    const accents = <Offset>[
      Offset(0.08, 0.81),
      Offset(0.15, 0.77),
      Offset(0.75, 0.82),
      Offset(0.84, 0.76),
      Offset(0.92, 0.81),
    ];
    final dotRadius = math.max(1.2, math.min(w, h) * 0.007);
    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < accents.length; i++) {
      dotPaint.color = i.isEven
          ? const Color(0x382DD4BF)
          : const Color(0x30FB7185);
      canvas.drawCircle(
        Offset(w * accents[i].dx, h * accents[i].dy),
        dotRadius,
        dotPaint,
      );
    }
  }

  void _paintForest(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Deep moonlit emerald-slate background
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(w * 0.5, 0),
          Offset(w * 0.5, h),
          const [Color(0xFF050E0C), Color(0xFF081713), Color(0xFF06110E)],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Moon and soft pale-jade halo at upper right
    final moonCenter = Offset(w * 0.80, h * 0.16);
    final moonRadius = math.min(w, h) * 0.075;

    canvas.drawCircle(
      moonCenter,
      moonRadius * 3.4,
      Paint()
        ..shader = ui.Gradient.radial(
          moonCenter,
          moonRadius * 3.4,
          const [Color(0x28A7F3D0), Color(0x1034D399), Color(0x00050E0C)],
          const [0.0, 0.45, 1.0],
        ),
    );

    canvas.drawCircle(
      moonCenter,
      moonRadius,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(moonCenter.dx, moonCenter.dy - moonRadius),
          Offset(moonCenter.dx, moonCenter.dy + moonRadius),
          const [Color(0x5CECFDF5), Color(0x40A7F3D0)],
        ),
    );

    // Distant evergreen treeline
    final farTrees = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.78)
      ..lineTo(w * 0.07, h * 0.69)
      ..lineTo(w * 0.14, h * 0.77)
      ..lineTo(w * 0.22, h * 0.67)
      ..lineTo(w * 0.30, h * 0.76)
      ..lineTo(w * 0.40, h * 0.70)
      ..lineTo(w * 0.50, h * 0.77)
      ..lineTo(w * 0.60, h * 0.68)
      ..lineTo(w * 0.70, h * 0.76)
      ..lineTo(w * 0.80, h * 0.66)
      ..lineTo(w * 0.90, h * 0.75)
      ..lineTo(w, h * 0.69)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(farTrees, Paint()..color = const Color(0xFF0B221B));

    // Foreground dark pine silhouettes
    final nearTrees = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.84)
      ..lineTo(w * 0.09, h * 0.74)
      ..lineTo(w * 0.17, h * 0.85)
      ..lineTo(w * 0.27, h * 0.76)
      ..lineTo(w * 0.37, h * 0.86)
      ..lineTo(w * 0.54, h * 0.83)
      ..lineTo(w * 0.66, h * 0.75)
      ..lineTo(w * 0.76, h * 0.85)
      ..lineTo(w * 0.87, h * 0.73)
      ..lineTo(w * 0.96, h * 0.84)
      ..lineTo(w, h * 0.80)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(nearTrees, Paint()..color = const Color(0xFF061510));

    // Scattered fireflies near edges and treeline
    const fireflies = <Offset>[
      Offset(0.08, 0.64),
      Offset(0.15, 0.72),
      Offset(0.24, 0.61),
      Offset(0.11, 0.44),
      Offset(0.86, 0.62),
      Offset(0.92, 0.71),
      Offset(0.77, 0.69),
      Offset(0.89, 0.46),
      Offset(0.36, 0.79),
      Offset(0.63, 0.78),
    ];

    final flyRadius = math.max(1.0, math.min(w, h) * 0.005);
    final glowPaint = Paint()..style = PaintingStyle.fill;
    final corePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < fireflies.length; i++) {
      final pos = Offset(w * fireflies[i].dx, h * fireflies[i].dy);
      glowPaint.color = const Color(0x1CBEF264);
      corePaint.color = i.isEven
          ? const Color(0x52D9F99D)
          : const Color(0x40A7F3D0);
      canvas.drawCircle(pos, flyRadius * 2.6, glowPaint);
      canvas.drawCircle(pos, flyRadius, corePaint);
    }
  }

  void _paintVolcano(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Deep volcanic obsidian sky
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(w * 0.5, 0),
          Offset(w * 0.5, h),
          const [Color(0xFF0C070A), Color(0xFF160C10), Color(0xFF11090C)],
          const [0.0, 0.58, 1.0],
        ),
    );

    // Warm ember atmospheric glow behind volcano peak
    final peakCenter = Offset(w * 0.74, h * 0.62);
    canvas.drawCircle(
      peakCenter,
      math.min(w, h) * 0.45,
      Paint()
        ..shader = ui.Gradient.radial(
          peakCenter,
          math.min(w, h) * 0.45,
          const [Color(0x2EEF4444), Color(0x12EA580C), Color(0x000C070A)],
          const [0.0, 0.5, 1.0],
        ),
    );

    // Distant volcanic ridge
    final farRidge = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.76)
      ..lineTo(w * 0.18, h * 0.67)
      ..lineTo(w * 0.38, h * 0.74)
      ..lineTo(w * 0.54, h * 0.68)
      ..lineTo(w * 0.70, h * 0.57)
      ..lineTo(w * 0.78, h * 0.57)
      ..lineTo(w * 0.94, h * 0.72)
      ..lineTo(w, h * 0.70)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(farRidge, Paint()..color = const Color(0xFF1C1015));

    // Molten crater rim and lava rivulet
    final lavaPath = Path()
      ..moveTo(w * 0.705, h * 0.575)
      ..lineTo(w * 0.775, h * 0.575)
      ..lineTo(w * 0.755, h * 0.63)
      ..lineTo(w * 0.79, h * 0.74)
      ..lineTo(w * 0.76, h * 0.74)
      ..lineTo(w * 0.73, h * 0.63)
      ..close();

    canvas.drawPath(
      lavaPath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(w * 0.74, h * 0.57),
          Offset(w * 0.77, h * 0.75),
          const [Color(0x66FB923C), Color(0x44EF4444)],
        ),
    );

    // Foreground dark basalt slopes
    final nearSlopes = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.84)
      ..lineTo(w * 0.22, h * 0.75)
      ..lineTo(w * 0.44, h * 0.85)
      ..lineTo(w * 0.66, h * 0.76)
      ..lineTo(w * 0.86, h * 0.84)
      ..lineTo(w, h * 0.79)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(nearSlopes, Paint()..color = const Color(0xFF0E080B));

    // Rising ember sparks
    const sparks = <Offset>[
      Offset(0.68, 0.48),
      Offset(0.73, 0.39),
      Offset(0.79, 0.45),
      Offset(0.84, 0.34),
      Offset(0.63, 0.53),
      Offset(0.89, 0.52),
      Offset(0.14, 0.62),
      Offset(0.21, 0.54),
      Offset(0.09, 0.47),
      Offset(0.92, 0.39),
    ];

    final sparkRadius = math.max(0.9, math.min(w, h) * 0.0045);
    final sparkPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < sparks.length; i++) {
      sparkPaint.color = i.isEven
          ? const Color(0x52FB923C)
          : const Color(0x40F87171);
      canvas.drawCircle(
        Offset(w * sparks[i].dx, h * sparks[i].dy),
        i % 3 == 0 ? sparkRadius * 1.3 : sparkRadius * 0.85,
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StudioArt oldDelegate) =>
      oldDelegate.studio != studio;
}
