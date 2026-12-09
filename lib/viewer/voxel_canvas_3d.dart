import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';

class DebrisParticle {
  DebrisParticle({
    required this.vx,
    required this.vy,
    required this.vz,
    required this.size,
    required this.spinSpeed,
    required this.phase,
    required this.color,
  });

  final double vx;
  final double vy;
  final double vz;
  final double size;
  final double spinSpeed;
  final double phase;
  final Color color;
}

class VoxelExplosionState {
  VoxelExplosionState({
    required this.row,
    required this.col,
    required this.attemptedOre,
    required this.expectedOre,
    required this.progress,
    required this.particles,
  });

  final int row;
  final int col;
  final OreType? attemptedOre;
  final OreType? expectedOre;
  final double progress;
  final List<DebrisParticle> particles;

  static VoxelExplosionState create({
    required int row,
    required int col,
    required OreType? attemptedOre,
    required OreType? expectedOre,
    required double progress,
  }) {
    final math.Random rng = math.Random(row * 31 + col * 17 + 42);
    final List<Color> palette = <Color>[
      const Color(0xFFEF4444),
      const Color(0xFFF97316),
      const Color(0xFFFACC15),
      const Color(0xFF1F2937),
      const Color(0xFF374151),
      if (attemptedOre != null) attemptedOre.baseColor,
      if (attemptedOre != null) attemptedOre.topColor,
    ];
    final List<DebrisParticle> particles = List<DebrisParticle>.generate(40, (
      int i,
    ) {
      final double angle = rng.nextDouble() * math.pi * 2;
      final double speed = 1.6 + rng.nextDouble() * 4.2;
      return DebrisParticle(
        vx: math.cos(angle) * speed,
        vy: 1.5 + rng.nextDouble() * 4.5,
        vz: 1.2 + rng.nextDouble() * 3.8,
        size: 0.08 + rng.nextDouble() * 0.14,
        spinSpeed: (rng.nextDouble() - 0.5) * 14.0,
        phase: rng.nextDouble() * math.pi * 2,
        color: palette[i % palette.length],
      );
    });
    return VoxelExplosionState(
      row: row,
      col: col,
      attemptedOre: attemptedOre,
      expectedOre: expectedOre,
      progress: progress,
      particles: particles,
    );
  }

  VoxelExplosionState copyWith({double? progress}) {
    return VoxelExplosionState(
      row: row,
      col: col,
      attemptedOre: attemptedOre,
      expectedOre: expectedOre,
      progress: progress ?? this.progress,
      particles: particles,
    );
  }
}

class VoxelCanvas3D extends StatefulWidget {
  const VoxelCanvas3D({
    super.key,
    required this.puzzle,
    required this.placedGrid,
    required this.markedXGrid,
    required this.selectedOre,
    required this.explosion,
    required this.lastPlacedRow,
    required this.lastPlacedCol,
    required this.placeAnimTick,
    required this.onCellTap,
  });

  final NonogramPuzzle puzzle;
  final List<List<OreType?>> placedGrid;
  final List<List<bool>> markedXGrid;
  final OreType? selectedOre; // null means 'X' barrier marker
  final VoxelExplosionState? explosion;
  final int? lastPlacedRow;
  final int? lastPlacedCol;
  final int placeAnimTick;
  final void Function(int row, int col) onCellTap;

  @override
  State<VoxelCanvas3D> createState() => VoxelCanvas3DState();
}

class VoxelCanvas3DState extends State<VoxelCanvas3D>
    with SingleTickerProviderStateMixin {
  double _yaw = -0.18;
  double _pitch = 0.08;
  static const double _cameraDist = 9.6;

  late final AnimationController _idleController;
  (int, int)? _aimedCell;
  Size _lastSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _idleController.dispose();
    super.dispose();
  }

  void resetCamera() {
    setState(() {
      _yaw = -0.18;
      _pitch = 0.08;
    });
  }

  Offset? getCellScreenCenter(int r, int c, [Size? overrideSize]) {
    final Size size = overrideSize ?? _lastSize;
    if (size.isEmpty) return null;
    final double cx = c - 2.0;
    final double cy = 2.0 - r;
    return _projectPoint(cx, cy, 0.2, size, _yaw, _pitch);
  }

  static Offset? _projectPoint(
    double x,
    double y,
    double z,
    Size size,
    double yaw,
    double pitch,
  ) {
    return _projectPointWithDepth(x, y, z, size, yaw, pitch)?.pos;
  }

  static ({Offset pos, double depth})? _projectPointWithDepth(
    double x,
    double y,
    double z,
    Size size,
    double yaw,
    double pitch,
  ) {
    final double cosY = math.cos(yaw);
    final double sinY = math.sin(yaw);
    final double x1 = x * cosY - z * sinY;
    final double z1 = x * sinY + z * cosY;

    final double cosP = math.cos(pitch);
    final double sinP = math.sin(pitch);
    final double y2 = y * cosP - z1 * sinP;
    final double z2 = y * sinP + z1 * cosP;

    final double depth = _cameraDist - z2;
    if (depth <= 0.4) return null;

    final double focal = math.min(size.width, size.height) * 1.04;
    final double centerX = size.width * 0.56;
    final double centerY = size.height * 0.57;
    final double sx = centerX + (x1 / depth) * focal;
    final double sy = centerY - (y2 / depth) * focal;
    return (pos: Offset(sx, sy), depth: depth);
  }

  (int, int)? _hitTestCell(Offset localPos, Size size) {
    final int n = widget.puzzle.size;
    (int, int)? best;
    double bestDist = double.infinity;
    final double maxRadius = math.min(size.width, size.height) * 0.11;

    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final Offset? center = getCellScreenCenter(r, c, size);
        if (center == null) continue;
        final double d = (center - localPos).distance;
        if (d < maxRadius && d < bestDist) {
          bestDist = d;
          best = (r, c);
        }
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        _lastSize = size;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (DragUpdateDetails details) {
            setState(() {
              _yaw = (_yaw + details.delta.dx * 0.007).clamp(-0.85, 0.85);
              _pitch = (_pitch + details.delta.dy * 0.006).clamp(-0.45, 0.55);
              _aimedCell = _hitTestCell(
                Offset(size.width * 0.5, size.height * 0.5),
                size,
              );
            });
          },
          onTapUp: (TapUpDetails details) {
            final (int, int)? hit = _hitTestCell(details.localPosition, size);
            if (hit != null) {
              setState(() {
                _aimedCell = hit;
              });
              widget.onCellTap(hit.$1, hit.$2);
            }
          },
          child: AnimatedBuilder(
            animation: _idleController,
            builder: (BuildContext context, Widget? child) {
              return CustomPaint(
                size: size,
                painter: _VoxelScenePainter(
                  puzzle: widget.puzzle,
                  placedGrid: widget.placedGrid,
                  markedXGrid: widget.markedXGrid,
                  selectedOre: widget.selectedOre,
                  explosion: widget.explosion,
                  lastPlacedRow: widget.lastPlacedRow,
                  lastPlacedCol: widget.lastPlacedCol,
                  placeAnimTick: widget.placeAnimTick,
                  yaw: _yaw,
                  pitch: _pitch,
                  idlePhase: _idleController.value,
                  aimedCell:
                      _aimedCell ??
                      _hitTestCell(
                        Offset(size.width * 0.5, size.height * 0.5),
                        size,
                      ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ProjectedQuad {
  _ProjectedQuad({
    required this.points,
    required this.depth,
    required this.color,
    this.strokeColor,
    this.strokeWidth = 0.8,
  });

  final List<Offset> points;
  final double depth;
  final Color color;
  final Color? strokeColor;
  final double strokeWidth;
}

class _VoxelScenePainter extends CustomPainter {
  _VoxelScenePainter({
    required this.puzzle,
    required this.placedGrid,
    required this.markedXGrid,
    required this.selectedOre,
    required this.explosion,
    required this.lastPlacedRow,
    required this.lastPlacedCol,
    required this.placeAnimTick,
    required this.yaw,
    required this.pitch,
    required this.idlePhase,
    required this.aimedCell,
  });

  final NonogramPuzzle puzzle;
  final List<List<OreType?>> placedGrid;
  final List<List<bool>> markedXGrid;
  final OreType? selectedOre;
  final VoxelExplosionState? explosion;
  final int? lastPlacedRow;
  final int? lastPlacedCol;
  final int placeAnimTick;
  final double yaw;
  final double pitch;
  final double idlePhase;
  final (int, int)? aimedCell;

  @override
  void paint(Canvas canvas, Size size) {
    // Screen shake during TNT blast
    double shakeX = 0;
    double shakeY = 0;
    if (explosion != null && explosion!.progress >= 0.20) {
      final double blastT = ((explosion!.progress - 0.20) / 0.80).clamp(
        0.0,
        1.0,
      );
      final double amp = (1.0 - blastT) * 12.0;
      shakeX = math.sin(blastT * 48.0) * amp;
      shakeY = math.cos(blastT * 39.0) * amp * 0.7;
    }

    canvas.save();
    canvas.translate(shakeX, shakeY);

    // 1. Sky-to-horizon gradient
    final Rect fullRect = Offset.zero & size;
    final Paint skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Color(0xFF0F172A),
          Color(0xFF1E293B),
          Color(0xFF334155),
          Color(0xFF111827),
        ],
        stops: <double>[0.0, 0.45, 0.72, 1.0],
      ).createShader(fullRect);
    canvas.drawRect(fullRect, skyPaint);

    // Blocky clouds
    _drawClouds(canvas, size);

    // 2. 3D perspective workshop stone-grid floor (y = -3.15)
    _drawFloorGrid(canvas, size);

    // 3. Collect 3D quads for Painter's algorithm
    final List<_ProjectedQuad> quads = <_ProjectedQuad>[];

    // Dark slate/oak 3D build canvas frame (z = -0.22..0.0)
    _addCubeQuads(
      quads,
      size: size,
      cx: 0,
      cy: 0,
      cz: -0.16,
      sx: 5.5,
      sy: 5.5,
      sz: 0.24,
      topColor: const Color(0xFF334155),
      frontColor: const Color(0xFF1E293B),
      sideColor: const Color(0xFF0F172A),
      strokeColor: const Color(0xFF475569),
    );

    // Recessed 5x5 grid slots + placed blocks + X markers
    final int n = puzzle.size;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final double cx = c - 2.0;
        final double cy = 2.0 - r;
        final bool isAimed = aimedCell == (r, c);
        final bool isCrater =
            explosion != null &&
            explosion!.row == r &&
            explosion!.col == c &&
            explosion!.progress >= 0.20;

        // Slot recess tile
        _addCubeQuads(
          quads,
          size: size,
          cx: cx,
          cy: cy,
          cz: -0.01,
          sx: 0.90,
          sy: 0.90,
          sz: 0.06,
          topColor: isCrater
              ? const Color(0xFF1C1917)
              : isAimed
              ? const Color(0xFF475569)
              : const Color(0xFF0F172A),
          frontColor: isCrater
              ? const Color(0xFF0C0A09)
              : const Color(0xFF1E293B),
          sideColor: const Color(0xFF090D16),
          strokeColor: isAimed
              ? const Color(0xFFFACC15)
              : const Color(0xFF334155),
          strokeWidth: isAimed ? 1.8 : 0.8,
        );

        final OreType? ore = placedGrid[r][c];
        if (ore != null) {
          final bool isNew = lastPlacedRow == r && lastPlacedCol == c;
          final double scale = isNew ? 0.94 : 0.90;
          _addCubeQuads(
            quads,
            size: size,
            cx: cx,
            cy: cy,
            cz: 0.45,
            sx: scale,
            sy: scale,
            sz: scale,
            topColor: ore.topColor,
            frontColor: ore.baseColor,
            sideColor: ore.sideColor,
            strokeColor: ore.darkColor,
            strokeWidth: 1.1,
          );
        } else if (markedXGrid[r][c]) {
          // Safe 'X' barrier marker
          _addCubeQuads(
            quads,
            size: size,
            cx: cx,
            cy: cy,
            cz: 0.14,
            sx: 0.56,
            sy: 0.56,
            sz: 0.22,
            topColor: const Color(0xFF64748B),
            frontColor: const Color(0xFF475569),
            sideColor: const Color(0xFF334155),
            strokeColor: const Color(0xFF94A3B8),
          );
        }
      }
    }

    // TNT block & debris
    if (explosion != null) {
      final double ex = explosion!.col - 2.0;
      final double ey = 2.0 - explosion!.row;
      if (explosion!.progress < 0.20) {
        final double pulse = 1.0 + math.sin(explosion!.progress * 50.0) * 0.14;
        _addCubeQuads(
          quads,
          size: size,
          cx: ex,
          cy: ey,
          cz: 0.52,
          sx: 0.96 * pulse,
          sy: 0.96 * pulse,
          sz: 0.96 * pulse,
          topColor: const Color(0xFFFCA5A5),
          frontColor: const Color(0xFFDC2626),
          sideColor: const Color(0xFF991B1B),
          strokeColor: Colors.white,
          strokeWidth: 1.6,
        );
      } else {
        final double t = ((explosion!.progress - 0.20) / 0.80).clamp(0.0, 1.0);
        for (final DebrisParticle p in explosion!.particles) {
          final double px = ex + p.vx * t * 1.3;
          final double py = ey + p.vy * t * 1.1 - 4.9 * t * t;
          final double pz = 0.4 + p.vz * t * 1.2;
          final double s = p.size * (1.0 - t * 0.5);
          if (s <= 0.01) continue;
          _addCubeQuads(
            quads,
            size: size,
            cx: px,
            cy: py,
            cz: pz,
            sx: s,
            sy: s,
            sz: s,
            topColor: p.color,
            frontColor: p.color,
            sideColor: p.color.withValues(alpha: 0.8),
          );
        }
      }
    }

    // Sort quads back-to-front
    quads.sort(
      (_ProjectedQuad a, _ProjectedQuad b) => b.depth.compareTo(a.depth),
    );
    for (final _ProjectedQuad q in quads) {
      final Path path = Path()..addPolygon(q.points, true);
      canvas.drawPath(path, Paint()..color = q.color);
      if (q.strokeColor != null) {
        canvas.drawPath(
          path,
          Paint()
            ..color = q.strokeColor!
            ..style = PaintingStyle.stroke
            ..strokeWidth = q.strokeWidth,
        );
      }
    }

    // Draw ore vein speckles & X labels on front faces
    _drawVoxelDetails(canvas, size);

    // Draw TNT label if priming
    if (explosion != null && explosion!.progress < 0.20) {
      final double ex = explosion!.col - 2.0;
      final double ey = 2.0 - explosion!.row;
      final Offset? p = VoxelCanvas3DState._projectPoint(
        ex,
        ey,
        1.05,
        size,
        yaw,
        pitch,
      );
      if (p != null) {
        _drawBadge(
          canvas,
          p,
          'TNT',
          bg: Colors.white,
          fg: const Color(0xFFDC2626),
          border: const Color(0xFFDC2626),
        );
      }
    }

    // Fireball core & shockwave
    if (explosion != null && explosion!.progress >= 0.20) {
      final double t = ((explosion!.progress - 0.20) / 0.80).clamp(0.0, 1.0);
      final double ex = explosion!.col - 2.0;
      final double ey = 2.0 - explosion!.row;
      final Offset? center = VoxelCanvas3DState._projectPoint(
        ex,
        ey,
        0.5,
        size,
        yaw,
        pitch,
      );
      if (center != null && t < 0.65) {
        final double alpha = (1.0 - t / 0.65).clamp(0.0, 1.0);
        canvas.drawCircle(
          center,
          24.0 + t * 90.0,
          Paint()
            ..color = const Color(0xFFF97316).withValues(alpha: alpha * 0.55),
        );
        canvas.drawCircle(
          center,
          12.0 + t * 44.0,
          Paint()
            ..color = const Color(0xFFFEF08A).withValues(alpha: alpha * 0.85),
        );
      }
    }

    // 4. 3D-Anchored color-coded Monogram clues
    _draw3DClues(canvas, size);

    canvas.restore();

    // 5. First-person center crosshair
    _drawCrosshair(canvas, size);

    // 6. Bottom-right 1st-person held 3D block
    _drawHeldBlock(canvas, size);

    // 7. Crimson edge blast flash
    if (explosion != null && explosion!.progress >= 0.20) {
      final double t = ((explosion!.progress - 0.20) / 0.80).clamp(0.0, 1.0);
      final double flashAlpha = ((1.0 - t) * 0.38).clamp(0.0, 0.38);
      canvas.drawRect(
        fullRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 28
          ..color = const Color(0xFFEF4444).withValues(alpha: flashAlpha),
      );
    }
  }

  void _drawClouds(Canvas canvas, Size size) {
    final Paint cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06);
    final double drift = idlePhase * 40.0;
    canvas.drawRect(
      Rect.fromLTWH((size.width * 0.12 + drift) % size.width, 28, 76, 18),
      cloudPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH((size.width * 0.62 + drift * 0.7) % size.width, 46, 94, 20),
      cloudPaint,
    );
  }

  void _drawFloorGrid(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = const Color(0xFF475569).withValues(alpha: 0.28)
      ..strokeWidth = 1.0;
    for (int i = -5; i <= 5; i++) {
      final Offset? a = VoxelCanvas3DState._projectPoint(
        i.toDouble(),
        -3.15,
        -4.0,
        size,
        yaw,
        pitch,
      );
      final Offset? b = VoxelCanvas3DState._projectPoint(
        i.toDouble(),
        -3.15,
        3.0,
        size,
        yaw,
        pitch,
      );
      if (a != null && b != null) canvas.drawLine(a, b, linePaint);
    }
    for (int z = -4; z <= 3; z++) {
      final Offset? a = VoxelCanvas3DState._projectPoint(
        -5.0,
        -3.15,
        z.toDouble(),
        size,
        yaw,
        pitch,
      );
      final Offset? b = VoxelCanvas3DState._projectPoint(
        5.0,
        -3.15,
        z.toDouble(),
        size,
        yaw,
        pitch,
      );
      if (a != null && b != null) canvas.drawLine(a, b, linePaint);
    }
  }

  void _addCubeQuads(
    List<_ProjectedQuad> out, {
    required Size size,
    required double cx,
    required double cy,
    required double cz,
    required double sx,
    required double sy,
    required double sz,
    required Color topColor,
    required Color frontColor,
    required Color sideColor,
    Color? strokeColor,
    double strokeWidth = 0.8,
  }) {
    final double hx = sx * 0.5;
    final double hy = sy * 0.5;
    final double hz = sz * 0.5;

    final List<(double, double, double)> v = <(double, double, double)>[
      (cx - hx, cy - hy, cz + hz), // 0: front-bottom-left
      (cx + hx, cy - hy, cz + hz), // 1: front-bottom-right
      (cx + hx, cy + hy, cz + hz), // 2: front-top-right
      (cx - hx, cy + hy, cz + hz), // 3: front-top-left
      (cx - hx, cy - hy, cz - hz), // 4: back-bottom-left
      (cx + hx, cy - hy, cz - hz), // 5: back-bottom-right
      (cx + hx, cy + hy, cz - hz), // 6: back-top-right
      (cx - hx, cy + hy, cz - hz), // 7: back-top-left
    ];

    void addFace(List<int> idx, Color color) {
      final List<Offset> pts = <Offset>[];
      double depthSum = 0;
      for (final int i in idx) {
        final (double x, double y, double z) = v[i];
        final ({Offset pos, double depth})? p =
            VoxelCanvas3DState._projectPointWithDepth(
              x,
              y,
              z,
              size,
              yaw,
              pitch,
            );
        if (p == null) return;
        pts.add(p.pos);
        depthSum += p.depth;
      }
      // 2D screen cross-product back-face culling (y increases downward)
      final Offset e1 = pts[1] - pts[0];
      final Offset e2 = pts[2] - pts[0];
      if (e1.dx * e2.dy - e1.dy * e2.dx >= 0) return;

      out.add(
        _ProjectedQuad(
          points: pts,
          depth: depthSum / idx.length,
          color: color,
          strokeColor: strokeColor,
          strokeWidth: strokeWidth,
        ),
      );
    }

    // Outward right-handed faces; screen back-face culling selects visible faces
    addFace(<int>[0, 1, 2, 3], frontColor);
    addFace(<int>[3, 2, 6, 7], topColor);
    addFace(<int>[4, 5, 1, 0], sideColor);
    addFace(<int>[1, 5, 6, 2], sideColor);
    addFace(<int>[4, 0, 3, 7], sideColor);
  }

  void _drawVoxelDetails(Canvas canvas, Size size) {
    final int n = puzzle.size;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final OreType? ore = placedGrid[r][c];
        final double cx = c - 2.0;
        final double cy = 2.0 - r;
        if (ore != null) {
          final Offset? p = VoxelCanvas3DState._projectPoint(
            cx,
            cy,
            0.92,
            size,
            yaw,
            pitch,
          );
          if (p != null) {
            final Paint vein = Paint()..color = ore.veinColor;
            canvas.drawRect(
              Rect.fromCenter(center: p, width: 6, height: 6),
              vein,
            );
            canvas.drawRect(
              Rect.fromCenter(
                center: p + const Offset(-7, -6),
                width: 4,
                height: 4,
              ),
              vein,
            );
            canvas.drawRect(
              Rect.fromCenter(
                center: p + const Offset(6, 5),
                width: 4,
                height: 4,
              ),
              vein,
            );
          }
        } else if (markedXGrid[r][c]) {
          final Offset? p = VoxelCanvas3DState._projectPoint(
            cx,
            cy,
            0.28,
            size,
            yaw,
            pitch,
          );
          if (p != null) {
            _drawBadge(
              canvas,
              p,
              'X',
              bg: const Color(0xFF334155),
              fg: const Color(0xFFE2E8F0),
              border: const Color(0xFF94A3B8),
            );
          }
        }
      }
    }
  }

  void _draw3DClues(Canvas canvas, Size size) {
    final List<List<OreClue>> rowClues = puzzle.rowClues;
    final List<List<OreClue>> colClues = puzzle.colClues;

    // Row clues anchored left of the 3D board, dynamically spaced to prevent clipping
    for (int r = 0; r < puzzle.size; r++) {
      final double cy = 2.0 - r;
      final bool satisfied = puzzle.isRowSatisfied(r, placedGrid);
      final List<OreClue> clues = rowClues[r];
      final Offset? anchor = VoxelCanvas3DState._projectPoint(
        -2.62,
        cy,
        0.10,
        size,
        yaw,
        pitch,
      );
      if (anchor == null || clues.isEmpty) continue;
      final double step = clues.length <= 1
          ? 0.0
          : math.min(
              22.0,
              math.max(13.0, (anchor.dx - 13.0) / (clues.length - 1)),
            );
      final double badgeWidth = clues.length >= 4 && step < 20.0 ? 17.5 : 20.5;
      for (int i = 0; i < clues.length; i++) {
        final OreClue clue = clues[clues.length - 1 - i];
        final Offset p = Offset(
          (anchor.dx - i * step).clamp(11.0, size.width - 11.0),
          anchor.dy,
        );
        _drawClueChip(canvas, p, clue, satisfied, width: badgeWidth);
      }
    }

    // Col clues anchored above the 3D board, dynamically spaced to prevent clipping
    for (int c = 0; c < puzzle.size; c++) {
      final double cx = c - 2.0;
      final bool satisfied = puzzle.isColSatisfied(c, placedGrid);
      final List<OreClue> clues = colClues[c];
      final Offset? anchor = VoxelCanvas3DState._projectPoint(
        cx,
        2.62,
        0.10,
        size,
        yaw,
        pitch,
      );
      if (anchor == null || clues.isEmpty) continue;
      final double step = clues.length <= 1
          ? 0.0
          : math.min(
              20.0,
              math.max(12.5, (anchor.dy - 12.0) / (clues.length - 1)),
            );
      final double badgeHeight = clues.length >= 4 && step < 18.0 ? 16.5 : 19.0;
      for (int i = 0; i < clues.length; i++) {
        final OreClue clue = clues[clues.length - 1 - i];
        final Offset p = Offset(
          anchor.dx,
          (anchor.dy - i * step).clamp(10.0, size.height - 10.0),
        );
        _drawClueChip(canvas, p, clue, satisfied, height: badgeHeight);
      }
    }
  }

  void _drawClueChip(
    Canvas canvas,
    Offset center,
    OreClue clue,
    bool satisfied, {
    double width = 20.5,
    double height = 19.0,
  }) {
    final Color bg = clue.ore?.baseColor ?? const Color(0xFF334155);
    final Color border = satisfied
        ? const Color(0xFF10B981)
        : Colors.white.withValues(alpha: 0.35);
    _drawBadge(
      canvas,
      center,
      '${clue.count}',
      bg: bg.withValues(alpha: satisfied ? 0.55 : 0.92),
      fg: Colors.white,
      border: border,
      borderWidth: satisfied ? 2.0 : 1.0,
      width: width,
      height: height,
    );
  }

  void _drawBadge(
    Canvas canvas,
    Offset center,
    String text, {
    required Color bg,
    required Color fg,
    required Color border,
    double borderWidth = 1.2,
    double width = 21.0,
    double height = 19.0,
  }) {
    final Rect rect = Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );
    final RRect rrect = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.drawRRect(rrect, Paint()..color = bg);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: fg,
          fontSize: width < 19 || height < 18 ? 9.5 : 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawCrosshair(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.5);
    final Color color = aimedCell != null
        ? const Color(0xFFFACC15)
        : Colors.white.withValues(alpha: 0.72);
    final Paint p = Paint()
      ..color = color
      ..strokeWidth = 2.0;
    canvas.drawLine(
      center + const Offset(-8, 0),
      center + const Offset(8, 0),
      p,
    );
    canvas.drawLine(
      center + const Offset(0, -8),
      center + const Offset(0, 8),
      p,
    );
  }

  void _drawHeldBlock(Canvas canvas, Size size) {
    final double bob = math.sin(idlePhase * math.pi * 2) * 5.0;
    final double recoil = explosion != null ? 16.0 : 0.0;
    final Offset base = Offset(
      size.width - 52 + recoil,
      size.height - 44 + bob + recoil,
    );
    final Color top = selectedOre?.topColor ?? const Color(0xFF94A3B8);
    final Color front = selectedOre?.baseColor ?? const Color(0xFF475569);
    final Color side = selectedOre?.sideColor ?? const Color(0xFF334155);
    final Color dark = selectedOre?.darkColor ?? const Color(0xFF1E293B);

    // Isometric mini held block with crisp bevel stroke & vein specks
    final Path frontPath = Path()
      ..moveTo(base.dx - 20, base.dy - 8)
      ..lineTo(base.dx + 4, base.dy)
      ..lineTo(base.dx + 4, base.dy + 24)
      ..lineTo(base.dx - 20, base.dy + 16)
      ..close();
    final Path sidePath = Path()
      ..moveTo(base.dx + 4, base.dy)
      ..lineTo(base.dx + 24, base.dy - 10)
      ..lineTo(base.dx + 24, base.dy + 14)
      ..lineTo(base.dx + 4, base.dy + 24)
      ..close();
    final Path topPath = Path()
      ..moveTo(base.dx - 20, base.dy - 8)
      ..lineTo(base.dx, base.dy - 18)
      ..lineTo(base.dx + 24, base.dy - 10)
      ..lineTo(base.dx + 4, base.dy)
      ..close();

    canvas.drawPath(frontPath, Paint()..color = front);
    canvas.drawPath(sidePath, Paint()..color = side);
    canvas.drawPath(topPath, Paint()..color = top);

    final Paint edgePaint = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(frontPath, edgePaint);
    canvas.drawPath(sidePath, edgePaint);
    canvas.drawPath(topPath, edgePaint);

    if (selectedOre != null) {
      final Paint veinPaint = Paint()..color = selectedOre!.veinColor;
      canvas.drawRect(
        Rect.fromLTWH(base.dx - 14, base.dy + 1, 5, 5),
        veinPaint,
      );
      canvas.drawRect(Rect.fromLTWH(base.dx - 5, base.dy + 8, 5, 5), veinPaint);
      canvas.drawRect(
        Rect.fromLTWH(base.dx + 11, base.dy + 1, 4, 4),
        veinPaint,
      );
    } else {
      final TextPainter tp = TextPainter(
        text: const TextSpan(
          text: 'X',
          style: TextStyle(
            color: Color(0xFFF8FAFC),
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(base.dx - 12, base.dy + 1));
    }
  }

  @override
  bool shouldRepaint(covariant _VoxelScenePainter oldDelegate) => true;
}
