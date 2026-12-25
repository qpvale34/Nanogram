import 'hex_relics.dart';
import 'nano_jewels.dart';
import '../edition.dart';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../services/studio_shop.dart';

/// Transparent fitted miniature isometric faceted collectible renderer.
class StudioCollectible extends StatelessWidget {
  const StudioCollectible({super.key, required this.item});

  final Studio item;

  @override
  Widget build(BuildContext context) {
    if (item.kind != StudioKind.badge &&
        item.kind != StudioKind.buddy &&
        item.kind != StudioKind.relic) {
      return const SizedBox.shrink();
    }
    return SizedBox.expand(
      child: CustomPaint(painter: _CollectiblePainter(item)),
    );
  }
}

class _CollectiblePainter extends CustomPainter {
  const _CollectiblePainter(this.item);

  final Studio item;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final s = math.min(size.width, size.height);
    canvas.save();
    canvas.translate((size.width - s) * 0.5, (size.height - s) * 0.5);
    canvas.scale(s / 100.0, s / 100.0);

    // Subtle ground contact shadow
    canvas.drawOval(
      const Rect.fromLTWH(20, 82, 60, 11),
      Paint()
        ..color = const Color(0x44000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    if (item.isSignature) {
      final index = item.index - Studio.signatureBadge.index;
      if (isHexApp) {
        paintHexRelic(canvas, index);
      } else {
        paintNanoJewel(canvas, index);
      }
      canvas.restore();
      return;
    }
    switch (item) {
      case Studio.badgeCrown:
        _paintCrown(canvas);
      case Studio.badgePhoenix:
        _paintPhoenix(canvas);
      case Studio.badgeKnight:
        _paintKnight(canvas);
      case Studio.badgePanda:
        _paintPanda(canvas);
      case Studio.buddyRobot:
        _paintRobot(canvas);
      case Studio.buddyCat:
        _paintCat(canvas);
      case Studio.buddyOwl:
        _paintOwl(canvas);
      case Studio.buddyDragon:
        _paintDragon(canvas);
      case Studio.relicLantern:
        _paintLantern(canvas);
      case Studio.relicShip:
        _paintShip(canvas);
      case Studio.relicCrystal:
        _paintCrystal(canvas);
      case Studio.relicPlanet:
        _paintPlanet(canvas);
      default:
        break;
    }

    canvas.restore();
  }

  void _poly(Canvas c, List<Offset> pts, Color color) {
    final p = Path()..addPolygon(pts, true);
    c.drawPath(p, Paint()..color = color);
  }

  void _gradPoly(
    Canvas c,
    List<Offset> pts,
    Offset from,
    Offset to,
    List<Color> colors,
  ) {
    final p = Path()..addPolygon(pts, true);
    c.drawPath(p, Paint()..shader = ui.Gradient.linear(from, to, colors));
  }

  void _edge(Canvas c, List<Offset> pts, Color color, [double width = 1.2]) {
    final p = Path()..addPolygon(pts, true);
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  void _glint(Canvas c, Offset center, double r, Color color) {
    final p = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r * 0.28, center.dy - r * 0.28)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx + r * 0.28, center.dy + r * 0.28)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r * 0.28, center.dy - r * 0.28)
      ..lineTo(center.dx - r, center.dy)
      ..lineTo(center.dx - r * 0.28, center.dy - r * 0.28)
      ..close();
    c.drawPath(p, Paint()..color = color);
  }

  void _paintCrown(Canvas c) {
    // Isometric faceted royal crown
    _gradPoly(
      c,
      const [
        Offset(16, 62),
        Offset(50, 76),
        Offset(84, 62),
        Offset(76, 40),
        Offset(50, 48),
        Offset(24, 40),
      ],
      const Offset(16, 40),
      const Offset(84, 76),
      const [Color(0xFFFDE047), Color(0xFFD97706)],
    );
    // Left & right facets
    _poly(c, const [
      Offset(16, 62),
      Offset(50, 76),
      Offset(50, 48),
      Offset(24, 40),
    ], const Color(0xFFF59E0B));
    _poly(c, const [
      Offset(50, 76),
      Offset(84, 62),
      Offset(76, 40),
      Offset(50, 48),
    ], const Color(0xFFB45309));
    // Crown spikes
    _poly(c, const [
      Offset(20, 44),
      Offset(24, 22),
      Offset(36, 42),
    ], const Color(0xFFFDE047));
    _poly(c, const [
      Offset(36, 42),
      Offset(50, 16),
      Offset(64, 42),
      Offset(50, 48),
    ], const Color(0xFFFEF08A));
    _poly(c, const [
      Offset(50, 16),
      Offset(64, 42),
      Offset(50, 48),
    ], const Color(0xFFF59E0B));
    _poly(c, const [
      Offset(64, 42),
      Offset(76, 22),
      Offset(80, 44),
    ], const Color(0xFFD97706));
    // Rim & velvet
    _poly(c, const [
      Offset(20, 66),
      Offset(50, 80),
      Offset(80, 66),
      Offset(84, 62),
      Offset(50, 76),
      Offset(16, 62),
    ], const Color(0xFFFEF08A));
    // Center ruby
    _poly(c, const [
      Offset(50, 52),
      Offset(57, 60),
      Offset(50, 68),
      Offset(43, 60),
    ], const Color(0xFFEF4444));
    _poly(c, const [
      Offset(50, 52),
      Offset(57, 60),
      Offset(50, 60),
    ], const Color(0xFFFCA5A5));
    // Side sapphires
    _poly(c, const [
      Offset(30, 54),
      Offset(35, 59),
      Offset(30, 64),
      Offset(25, 59),
    ], const Color(0xFF38BDF8));
    _poly(c, const [
      Offset(70, 54),
      Offset(75, 59),
      Offset(70, 64),
      Offset(65, 59),
    ], const Color(0xFF38BDF8));
    _edge(c, const [
      Offset(16, 62),
      Offset(50, 76),
      Offset(84, 62),
      Offset(76, 22),
      Offset(64, 42),
      Offset(50, 16),
      Offset(36, 42),
      Offset(24, 22),
    ], const Color(0xFF78350F));
    _glint(c, const Offset(50, 16), 5.5, const Color(0xFFFFFFFF));
  }

  void _paintPhoenix(Canvas c) {
    // Wing left
    _gradPoly(
      c,
      const [Offset(46, 52), Offset(14, 26), Offset(18, 48), Offset(38, 62)],
      const Offset(14, 26),
      const Offset(46, 62),
      const [Color(0xFFFDE047), Color(0xFFEF4444)],
    );
    // Wing right
    _gradPoly(
      c,
      const [Offset(54, 52), Offset(86, 26), Offset(82, 48), Offset(62, 62)],
      const Offset(86, 26),
      const Offset(54, 62),
      const [Color(0xFFF97316), Color(0xFFB91C1C)],
    );
    // Tail feathers
    _poly(c, const [
      Offset(44, 64),
      Offset(50, 86),
      Offset(56, 64),
    ], const Color(0xFFDC2626));
    _poly(c, const [
      Offset(46, 64),
      Offset(50, 78),
      Offset(54, 64),
    ], const Color(0xFFFACC15));
    // Body & crest
    _poly(c, const [
      Offset(50, 20),
      Offset(60, 44),
      Offset(50, 68),
      Offset(40, 44),
    ], const Color(0xFFF97316));
    _poly(c, const [
      Offset(50, 20),
      Offset(60, 44),
      Offset(50, 68),
    ], const Color(0xFFEA580C));
    _poly(c, const [
      Offset(50, 12),
      Offset(55, 24),
      Offset(45, 24),
    ], const Color(0xFFFEF08A));
    _glint(c, const Offset(50, 34), 4.5, const Color(0xFFFFFFFF));
  }

  void _paintKnight(Canvas c) {
    // Faceted isometric shield
    _poly(c, const [
      Offset(22, 22),
      Offset(50, 16),
      Offset(50, 84),
      Offset(26, 64),
    ], const Color(0xFF94A3B8));
    _poly(c, const [
      Offset(50, 16),
      Offset(78, 22),
      Offset(74, 64),
      Offset(50, 84),
    ], const Color(0xFF475569));
    // Inner crest
    _poly(c, const [
      Offset(30, 28),
      Offset(50, 23),
      Offset(50, 74),
      Offset(33, 58),
    ], const Color(0xFF38BDF8));
    _poly(c, const [
      Offset(50, 23),
      Offset(70, 28),
      Offset(67, 58),
      Offset(50, 74),
    ], const Color(0xFF0284C7));
    // Gold chevron
    _poly(c, const [
      Offset(36, 44),
      Offset(50, 36),
      Offset(64, 44),
      Offset(50, 52),
    ], const Color(0xFFFACC15));
    _edge(
      c,
      const [
        Offset(22, 22),
        Offset(50, 16),
        Offset(78, 22),
        Offset(74, 64),
        Offset(50, 84),
        Offset(26, 64),
      ],
      const Color(0xFF1E293B),
      1.5,
    );
    _glint(c, const Offset(34, 28), 4.5, const Color(0xFFFFFFFF));
  }

  void _paintPanda(Canvas c) {
    // Ears
    _poly(c, const [
      Offset(22, 26),
      Offset(34, 20),
      Offset(38, 34),
      Offset(24, 36),
    ], const Color(0xFF1E293B));
    _poly(c, const [
      Offset(78, 26),
      Offset(66, 20),
      Offset(62, 34),
      Offset(76, 36),
    ], const Color(0xFF0F172A));
    // Head
    _poly(c, const [
      Offset(24, 36),
      Offset(50, 24),
      Offset(50, 78),
      Offset(24, 64),
    ], const Color(0xFFF8FAFC));
    _poly(c, const [
      Offset(50, 24),
      Offset(76, 36),
      Offset(76, 64),
      Offset(50, 78),
    ], const Color(0xFFE2E8F0));
    // Eye patches
    _poly(c, const [
      Offset(31, 44),
      Offset(43, 42),
      Offset(41, 56),
      Offset(30, 54),
    ], const Color(0xFF1E293B));
    _poly(c, const [
      Offset(57, 42),
      Offset(69, 44),
      Offset(70, 54),
      Offset(59, 56),
    ], const Color(0xFF0F172A));
    // Eyes
    c.drawCircle(
      const Offset(37, 49),
      2.5,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    c.drawCircle(
      const Offset(63, 49),
      2.5,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    // Nose
    _poly(c, const [
      Offset(46, 58),
      Offset(54, 58),
      Offset(50, 64),
    ], const Color(0xFF0F172A));
    _edge(c, const [
      Offset(24, 36),
      Offset(50, 24),
      Offset(76, 36),
      Offset(76, 64),
      Offset(50, 78),
      Offset(24, 64),
    ], const Color(0xFF334155));
  }

  void _paintRobot(Canvas c) {
    // Antenna
    c.drawLine(
      const Offset(50, 14),
      const Offset(50, 24),
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..strokeWidth = 2.5,
    );
    c.drawCircle(
      const Offset(50, 13),
      3.5,
      Paint()..color = const Color(0xFF38BDF8),
    );
    // Head cube
    _poly(c, const [
      Offset(26, 30),
      Offset(50, 22),
      Offset(74, 30),
      Offset(50, 38),
    ], const Color(0xFFCBD5E1));
    _poly(c, const [
      Offset(26, 30),
      Offset(50, 38),
      Offset(50, 62),
      Offset(26, 54),
    ], const Color(0xFF94A3B8));
    _poly(c, const [
      Offset(50, 38),
      Offset(74, 30),
      Offset(74, 54),
      Offset(50, 62),
    ], const Color(0xFF64748B));
    // Visor
    _poly(c, const [
      Offset(32, 38),
      Offset(48, 43),
      Offset(48, 52),
      Offset(32, 47),
    ], const Color(0xFF0F172A));
    _poly(c, const [
      Offset(52, 43),
      Offset(68, 38),
      Offset(68, 47),
      Offset(52, 52),
    ], const Color(0xFF0F172A));
    c.drawCircle(
      const Offset(40, 45),
      2.5,
      Paint()..color = const Color(0xFF22D3EE),
    );
    c.drawCircle(
      const Offset(60, 45),
      2.5,
      Paint()..color = const Color(0xFF22D3EE),
    );
    // Torso
    _poly(c, const [
      Offset(34, 60),
      Offset(50, 66),
      Offset(50, 82),
      Offset(34, 76),
    ], const Color(0xFF64748B));
    _poly(c, const [
      Offset(50, 66),
      Offset(66, 60),
      Offset(66, 76),
      Offset(50, 82),
    ], const Color(0xFF475569));
    _glint(c, const Offset(34, 29), 4, const Color(0xFFFFFFFF));
  }

  void _paintCat(Canvas c) {
    // Ears
    _poly(c, const [
      Offset(26, 38),
      Offset(28, 18),
      Offset(42, 32),
    ], const Color(0xFFF59E0B));
    _poly(c, const [
      Offset(74, 38),
      Offset(72, 18),
      Offset(58, 32),
    ], const Color(0xFFD97706));
    // Head
    _poly(c, const [
      Offset(26, 38),
      Offset(50, 28),
      Offset(50, 66),
      Offset(26, 56),
    ], const Color(0xFFFBBF24));
    _poly(c, const [
      Offset(50, 28),
      Offset(74, 38),
      Offset(74, 56),
      Offset(50, 66),
    ], const Color(0xFFF59E0B));
    // Eyes & nose
    c.drawCircle(
      const Offset(39, 46),
      3,
      Paint()..color = const Color(0xFF10B981),
    );
    c.drawCircle(
      const Offset(61, 46),
      3,
      Paint()..color = const Color(0xFF10B981),
    );
    _poly(c, const [
      Offset(47, 52),
      Offset(53, 52),
      Offset(50, 56),
    ], const Color(0xFFF43F5E));
    // Body
    _poly(c, const [
      Offset(34, 60),
      Offset(50, 66),
      Offset(50, 82),
      Offset(34, 76),
    ], const Color(0xFFF59E0B));
    _poly(c, const [
      Offset(50, 66),
      Offset(66, 60),
      Offset(66, 76),
      Offset(50, 82),
    ], const Color(0xFFB45309));
    _glint(c, const Offset(36, 34), 3.5, const Color(0xFFFFFFFF));
  }

  void _paintOwl(Canvas c) {
    // Body
    _poly(c, const [
      Offset(26, 34),
      Offset(50, 22),
      Offset(50, 80),
      Offset(26, 66),
    ], const Color(0xFF8B5CF6));
    _poly(c, const [
      Offset(50, 22),
      Offset(74, 34),
      Offset(74, 66),
      Offset(50, 80),
    ], const Color(0xFF6D28D9));
    // Ear tufts
    _poly(c, const [
      Offset(26, 34),
      Offset(22, 20),
      Offset(36, 28),
    ], const Color(0xFF7C3AED));
    _poly(c, const [
      Offset(74, 34),
      Offset(78, 20),
      Offset(64, 28),
    ], const Color(0xFF5B21B6));
    // Eyes
    c.drawCircle(
      const Offset(39, 44),
      7,
      Paint()..color = const Color(0xFFFDE047),
    );
    c.drawCircle(
      const Offset(61, 44),
      7,
      Paint()..color = const Color(0xFFFDE047),
    );
    c.drawCircle(
      const Offset(39, 44),
      3.2,
      Paint()..color = const Color(0xFF0F172A),
    );
    c.drawCircle(
      const Offset(61, 44),
      3.2,
      Paint()..color = const Color(0xFF0F172A),
    );
    // Beak
    _poly(c, const [
      Offset(46, 48),
      Offset(54, 48),
      Offset(50, 58),
    ], const Color(0xFFF97316));
    _glint(c, const Offset(37, 42), 3, const Color(0xFFFFFFFF));
  }

  void _paintDragon(Canvas c) {
    // Wings
    _poly(c, const [
      Offset(38, 48),
      Offset(12, 24),
      Offset(20, 52),
    ], const Color(0xFF10B981));
    _poly(c, const [
      Offset(62, 48),
      Offset(88, 24),
      Offset(80, 52),
    ], const Color(0xFF059669));
    // Head & body
    _poly(c, const [
      Offset(34, 34),
      Offset(50, 22),
      Offset(50, 80),
      Offset(34, 68),
    ], const Color(0xFF34D399));
    _poly(c, const [
      Offset(50, 22),
      Offset(66, 34),
      Offset(66, 68),
      Offset(50, 80),
    ], const Color(0xFF059669));
    // Horns
    _poly(c, const [
      Offset(38, 28),
      Offset(32, 14),
      Offset(44, 24),
    ], const Color(0xFFFDE047));
    _poly(c, const [
      Offset(62, 28),
      Offset(68, 14),
      Offset(56, 24),
    ], const Color(0xFFFACC15));
    // Eyes
    c.drawCircle(
      const Offset(42, 40),
      2.5,
      Paint()..color = const Color(0xFFEF4444),
    );
    c.drawCircle(
      const Offset(58, 40),
      2.5,
      Paint()..color = const Color(0xFFEF4444),
    );
    _glint(c, const Offset(50, 28), 4, const Color(0xFFFFFFFF));
  }

  void _paintLantern(Canvas c) {
    // Top cap
    _poly(c, const [
      Offset(34, 26),
      Offset(50, 18),
      Offset(66, 26),
      Offset(50, 34),
    ], const Color(0xFF334155));
    // Glowing core
    _gradPoly(
      c,
      const [Offset(32, 34), Offset(50, 40), Offset(50, 72), Offset(32, 64)],
      const Offset(32, 34),
      const Offset(50, 72),
      const [Color(0xFFFEF08A), Color(0xFFF97316)],
    );
    _gradPoly(
      c,
      const [Offset(50, 40), Offset(68, 34), Offset(68, 64), Offset(50, 72)],
      const Offset(50, 40),
      const Offset(68, 64),
      const [Color(0xFFFACC15), Color(0xFFEA580C)],
    );
    // Base
    _poly(c, const [
      Offset(30, 66),
      Offset(50, 74),
      Offset(70, 66),
      Offset(50, 82),
    ], const Color(0xFF1E293B));
    _edge(
      c,
      const [
        Offset(32, 34),
        Offset(50, 40),
        Offset(68, 34),
        Offset(68, 64),
        Offset(50, 72),
        Offset(32, 64),
      ],
      const Color(0xFF475569),
      1.5,
    );
    _glint(c, const Offset(44, 48), 5, const Color(0xFFFFFFFF));
  }

  void _paintShip(Canvas c) {
    // Hull
    _poly(c, const [
      Offset(20, 62),
      Offset(50, 74),
      Offset(50, 82),
      Offset(26, 70),
    ], const Color(0xFF92400E));
    _poly(c, const [
      Offset(50, 74),
      Offset(80, 62),
      Offset(74, 70),
      Offset(50, 82),
    ], const Color(0xFF78350F));
    // Mast
    c.drawLine(
      const Offset(50, 20),
      const Offset(50, 72),
      Paint()
        ..color = const Color(0xFF451A03)
        ..strokeWidth = 2.5,
    );
    // Sails
    _poly(c, const [
      Offset(50, 22),
      Offset(28, 52),
      Offset(50, 56),
    ], const Color(0xFFF8FAFC));
    _poly(c, const [
      Offset(50, 26),
      Offset(74, 50),
      Offset(50, 54),
    ], const Color(0xFFE2E8F0));
    _glint(c, const Offset(42, 36), 4, const Color(0xFFFFFFFF));
  }

  void _paintCrystal(Canvas c) {
    // Faceted prism
    _gradPoly(
      c,
      const [Offset(50, 14), Offset(32, 42), Offset(50, 84)],
      const Offset(32, 14),
      const Offset(50, 84),
      const [Color(0xFFA5F3FC), Color(0xFF0284C7)],
    );
    _gradPoly(
      c,
      const [Offset(50, 14), Offset(68, 42), Offset(50, 84)],
      const Offset(50, 14),
      const Offset(68, 84),
      const [Color(0xFF38BDF8), Color(0xFF1D4ED8)],
    );
    _poly(c, const [
      Offset(50, 14),
      Offset(40, 42),
      Offset(50, 54),
      Offset(60, 42),
    ], const Color(0xFFE0F2FE));
    _edge(c, const [
      Offset(50, 14),
      Offset(68, 42),
      Offset(50, 84),
      Offset(32, 42),
    ], const Color(0xFFBAE6FD));
    _glint(c, const Offset(50, 26), 6, const Color(0xFFFFFFFF));
  }

  void _paintPlanet(Canvas c) {
    // Planet sphere
    c.drawCircle(
      const Offset(50, 50),
      22,
      Paint()
        ..shader = ui.Gradient.radial(const Offset(42, 40), 28, const [
          Color(0xFFC084FC),
          Color(0xFF7E22CE),
          Color(0xFF3B0764),
        ]),
    );
    // Isometric ring
    c.save();
    c.translate(50, 50);
    c.rotate(-0.35);
    c.drawOval(
      const Rect.fromLTWH(-36, -9, 72, 18),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..color = const Color(0xFFFDE047),
    );
    c.restore();
    _glint(c, const Offset(38, 36), 4.5, const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(covariant _CollectiblePainter oldDelegate) =>
      oldDelegate.item != item;
}
