import 'dart:math' as math;

import 'package:flutter/material.dart';

class GoldCup extends StatelessWidget {
  const GoldCup({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _GoldCupPainter(),
      child: const SizedBox.expand(),
    );
  }
}

enum _VoxelTone { baseDark, gold, highlight }

class _Voxel {
  const _Voxel(this.x, this.y, this.z, [this.tone = _VoxelTone.gold]);

  final int x;
  final int y;
  final int z;
  final _VoxelTone tone;
}

class _GoldCupPainter extends CustomPainter {
  const _GoldCupPainter();

  static final List<_Voxel> _voxels = _buildTrophyVoxels();

  static List<_Voxel> _buildTrophyVoxels() {
    final List<_Voxel> list = <_Voxel>[];

    // Base plinth (z = 0..1)
    for (int x = -2; x <= 2; x++) {
      for (int y = -2; y <= 2; y++) {
        list.add(_Voxel(x, y, 0, _VoxelTone.baseDark));
      }
    }
    for (int x = -1; x <= 1; x++) {
      for (int y = -1; y <= 1; y++) {
        list.add(_Voxel(x, y, 1, _VoxelTone.baseDark));
      }
    }

    // Stem (z = 2..3)
    list.add(const _Voxel(0, 0, 2, _VoxelTone.gold));
    list.add(const _Voxel(0, 0, 3, _VoxelTone.gold));

    // Lower cup flare (z = 4)
    for (int x = -1; x <= 1; x++) {
      for (int y = -1; y <= 1; y++) {
        list.add(_Voxel(x, y, 4, _VoxelTone.gold));
      }
    }

    // Main cup body (z = 5..7)
    for (int z = 5; z <= 7; z++) {
      for (int x = -2; x <= 2; x++) {
        for (int y = -1; y <= 1; y++) {
          final isRimHighlight = z == 7 && (x == 0 || x == -1) && y == 1;
          list.add(
            _Voxel(
              x,
              y,
              z,
              isRimHighlight ? _VoxelTone.highlight : _VoxelTone.gold,
            ),
          );
        }
      }
    }

    // Top rim (z = 8) - hollow center feel with bright rim
    for (int x = -2; x <= 2; x++) {
      for (int y = -1; y <= 1; y++) {
        if (x.abs() == 2 || y.abs() == 1) {
          list.add(_Voxel(x, y, 8, _VoxelTone.highlight));
        }
      }
    }

    // Left handle (x = -3..-4, z = 5..7)
    list.add(const _Voxel(-3, 0, 7, _VoxelTone.gold));
    list.add(const _Voxel(-4, 0, 7, _VoxelTone.gold));
    list.add(const _Voxel(-4, 0, 6, _VoxelTone.gold));
    list.add(const _Voxel(-4, 0, 5, _VoxelTone.gold));
    list.add(const _Voxel(-3, 0, 5, _VoxelTone.gold));

    // Right handle (x = 3..4, z = 5..7)
    list.add(const _Voxel(3, 0, 7, _VoxelTone.gold));
    list.add(const _Voxel(4, 0, 7, _VoxelTone.gold));
    list.add(const _Voxel(4, 0, 6, _VoxelTone.gold));
    list.add(const _Voxel(4, 0, 5, _VoxelTone.gold));
    list.add(const _Voxel(3, 0, 5, _VoxelTone.gold));

    // Painter's algorithm sort: back-to-front in isometric view
    list.sort((a, b) {
      final depthA = a.x + a.y + a.z;
      final depthB = b.x + b.y + b.z;
      if (depthA != depthB) return depthA.compareTo(depthB);
      if (a.z != b.z) return a.z.compareTo(b.z);
      return a.x.compareTo(b.x);
    });

    return list;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Isometric projection unit:
    // Width spans roughly 10 * dx, height spans roughly 14 * dy.
    final double unit = math.min(size.width / 10.5, size.height / 11.5);
    final double dx = unit * 0.8660254; // cos(30 deg)
    final double dy = unit * 0.5; // sin(30 deg)
    final double dz = unit;

    final Offset origin = Offset(size.width * 0.5, size.height * 0.80);

    Offset project(double x, double y, double z) {
      return Offset(
        origin.dx + (x - y) * dx,
        origin.dy + (x + y) * dy - z * dz,
      );
    }

    for (final voxel in _voxels) {
      _drawVoxel(canvas, project, voxel);
    }

    // Glints on the cup
    _drawGlint(
      canvas,
      project(-1.4, 1.2, 7.6),
      unit * 0.72,
      const Color(0xFFFFFBE6),
    );
    _drawGlint(
      canvas,
      project(1.7, 1.1, 6.2),
      unit * 0.48,
      const Color(0xFFFFF3B0),
    );
    _drawGlint(
      canvas,
      project(-3.8, 0.2, 7.3),
      unit * 0.40,
      const Color(0xFFFFFBE6),
    );
  }

  void _drawVoxel(
    Canvas canvas,
    Offset Function(double x, double y, double z) project,
    _Voxel v,
  ) {
    final double x = v.x.toDouble();
    final double y = v.y.toDouble();
    final double z = v.z.toDouble();

    final Color topColor;
    final Color leftColor;
    final Color rightColor;

    switch (v.tone) {
      case _VoxelTone.baseDark:
        topColor = const Color(0xFFD49B27);
        leftColor = const Color(0xFF9E6B13);
        rightColor = const Color(0xFF6B4408);
      case _VoxelTone.gold:
        topColor = const Color(0xFFFFE066);
        leftColor = const Color(0xFFF5B700);
        rightColor = const Color(0xFFC27D00);
      case _VoxelTone.highlight:
        topColor = const Color(0xFFFFF6B3);
        leftColor = const Color(0xFFFFD43B);
        rightColor = const Color(0xFFE09F00);
    }

    // Top face (z + 1)
    final Path topFace = Path()
      ..moveTo(project(x, y, z + 1).dx, project(x, y, z + 1).dy)
      ..lineTo(project(x + 1, y, z + 1).dx, project(x + 1, y, z + 1).dy)
      ..lineTo(project(x + 1, y + 1, z + 1).dx, project(x + 1, y + 1, z + 1).dy)
      ..lineTo(project(x, y + 1, z + 1).dx, project(x, y + 1, z + 1).dy)
      ..close();

    // Left-front face (y + 1)
    final Path leftFace = Path()
      ..moveTo(project(x, y + 1, z + 1).dx, project(x, y + 1, z + 1).dy)
      ..lineTo(project(x + 1, y + 1, z + 1).dx, project(x + 1, y + 1, z + 1).dy)
      ..lineTo(project(x + 1, y + 1, z).dx, project(x + 1, y + 1, z).dy)
      ..lineTo(project(x, y + 1, z).dx, project(x, y + 1, z).dy)
      ..close();

    // Right-front face (x + 1)
    final Path rightFace = Path()
      ..moveTo(project(x + 1, y, z + 1).dx, project(x + 1, y, z + 1).dy)
      ..lineTo(project(x + 1, y + 1, z + 1).dx, project(x + 1, y + 1, z + 1).dy)
      ..lineTo(project(x + 1, y + 1, z).dx, project(x + 1, y + 1, z).dy)
      ..lineTo(project(x + 1, y, z).dx, project(x + 1, y, z).dy)
      ..close();

    final Paint fillPaint = Paint()..style = PaintingStyle.fill;
    canvas.drawPath(topFace, fillPaint..color = topColor);
    canvas.drawPath(leftFace, fillPaint..color = leftColor);
    canvas.drawPath(rightFace, fillPaint..color = rightColor);

    final Paint edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = const Color(0xFF4A2E00).withValues(alpha: 0.35);
    canvas.drawPath(topFace, edgePaint);
    canvas.drawPath(leftFace, edgePaint);
    canvas.drawPath(rightFace, edgePaint);
  }

  void _drawGlint(Canvas canvas, Offset center, double radius, Color color) {
    final double inner = radius * 0.22;
    final Path star = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + inner, center.dy - inner)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx + inner, center.dy + inner)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - inner, center.dy + inner)
      ..lineTo(center.dx - radius, center.dy)
      ..lineTo(center.dx - inner, center.dy - inner)
      ..close();

    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.fill
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _GoldCupPainter oldDelegate) => false;
}
