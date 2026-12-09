// ignore_for_file: library_private_types_in_public_api

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/nonogram_puzzle.dart';

class DebrisParticle {
  const DebrisParticle({
    required this.origin,
    required this.velocity,
    required this.size,
    required this.color,
    required this.spinX,
    required this.spinY,
  });

  final _Vec3 origin;
  final _Vec3 velocity;
  final double size;
  final Color color;
  final double spinX;
  final double spinY;
}

class VoxelExplosionState {
  const VoxelExplosionState({
    required this.layer,
    required this.row,
    required this.col,
    required this.attemptedOre,
    required this.expectedOre,
    required this.progress,
    required this.debris,
  });

  factory VoxelExplosionState.create({
    required int layer,
    required int row,
    required int col,
    required OreType? attemptedOre,
    required OreType? expectedOre,
    required double progress,
    int puzzleSize = 5,
    int puzzleDepth = 1,
  }) {
    final math.Random rng = math.Random(layer * 97 + row * 31 + col * 13 + 7);
    final _Vec3 center = _Vec3(
      col - (puzzleSize - 1) / 2.0,
      0.44 + layer + 0.5,
      row - (puzzleDepth - 1) / 2.0,
    );
    final List<Color> palette = <Color>[
      attemptedOre?.baseColor ?? const Color(0xFFEF4444),
      attemptedOre?.topColor ?? const Color(0xFFFCA5A5),
      const Color(0xFFEF4444),
      const Color(0xFFF97316),
      const Color(0xFFFDE047),
      const Color(0xFF1F2937),
    ];
    final List<DebrisParticle> particles = List<DebrisParticle>.generate(40, (
      int index,
    ) {
      final double angle = rng.nextDouble() * math.pi * 2;
      final double speed = 2.0 + rng.nextDouble() * 4.4;
      return DebrisParticle(
        origin: _Vec3(
          center.x + (rng.nextDouble() - 0.5) * 0.4,
          center.y + (rng.nextDouble() - 0.5) * 0.4,
          center.z + (rng.nextDouble() - 0.5) * 0.4,
        ),
        velocity: _Vec3(
          math.cos(angle) * speed,
          2.2 + rng.nextDouble() * 4.6,
          math.sin(angle) * speed,
        ),
        size: 0.11 + rng.nextDouble() * 0.16,
        color: palette[index % palette.length],
        spinX: (rng.nextDouble() - 0.5) * 10,
        spinY: (rng.nextDouble() - 0.5) * 10,
      );
    });
    return VoxelExplosionState(
      layer: layer,
      row: row,
      col: col,
      attemptedOre: attemptedOre,
      expectedOre: expectedOre,
      progress: progress,
      debris: particles,
    );
  }

  final int layer;
  final int row;
  final int col;
  final OreType? attemptedOre;
  final OreType? expectedOre;
  final double progress;
  final List<DebrisParticle> debris;

  VoxelExplosionState copyWith({double? progress}) {
    return VoxelExplosionState(
      layer: layer,
      row: row,
      col: col,
      attemptedOre: attemptedOre,
      expectedOre: expectedOre,
      progress: progress ?? this.progress,
      debris: debris,
    );
  }
}

class VoxelCanvas3D extends StatefulWidget {
  const VoxelCanvas3D({
    super.key,
    required this.puzzle,
    required this.selectedLayer,
    required this.confirmedLayers,
    required this.draftLayers,
    required this.markedLayers,
    required this.workbenchOpen,
    required this.explosion,
    required this.confirmAnimTick,
    required this.onPlatformCellTap,
  });

  final NonogramPuzzle puzzle;
  final int selectedLayer;
  final List<bool> confirmedLayers;
  final List<List<List<OreType?>>> draftLayers;
  final List<List<List<bool>>> markedLayers;
  final bool workbenchOpen;
  final VoxelExplosionState? explosion;
  final int confirmAnimTick;
  final void Function(int row, int col) onPlatformCellTap;

  @override
  State<VoxelCanvas3D> createState() => VoxelCanvas3DState();
}

class VoxelCanvas3DState extends State<VoxelCanvas3D>
    with SingleTickerProviderStateMixin {
  static const double _pedestalTop = 0.44;
  static const double _heroYaw = 0.34;
  static const double _heroPitch = 0.36;
  static const double _heroZoom = 1.0;

  double _yaw = _heroYaw;
  double _pitch = _heroPitch;
  double _zoom = _heroZoom;
  double _baseZoom = _heroZoom;

  late double _smoothFocusY;
  double _confirmPop = 1.0;
  bool _isDragging = false;
  Size _viewportSize = Size.zero;

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  double get _targetFocusY => widget.workbenchOpen
      ? (_pedestalTop + widget.selectedLayer + 0.5)
      : (_pedestalTop + widget.puzzle.height * 0.45);

  @override
  void initState() {
    super.initState();
    _smoothFocusY = _targetFocusY;
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant VoxelCanvas3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.confirmAnimTick != oldWidget.confirmAnimTick) {
      _confirmPop = 0.0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final double dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;

    bool dirty = false;
    final double targetY = _targetFocusY;
    if ((_smoothFocusY - targetY).abs() > 0.001) {
      _smoothFocusY += (targetY - _smoothFocusY) * (1.0 - math.exp(-dt * 9.0));
      dirty = true;
    }

    if (_confirmPop < 1.0) {
      _confirmPop = (_confirmPop + dt * 2.2).clamp(0.0, 1.0);
      dirty = true;
    }

    if (!widget.workbenchOpen && !_isDragging && widget.explosion == null) {
      _yaw += dt * 0.35;
      dirty = true;
    }

    if (dirty && mounted) {
      setState(() {});
    }
  }

  void resetCamera() {
    setState(() {
      _yaw = _heroYaw;
      _pitch = _heroPitch;
      _zoom = _heroZoom;
    });
  }

  Offset? getPlatformSlotScreenCenter(int col, {Size? overrideSize}) {
    return getPlatformCellScreenCenter(0, col, overrideSize: overrideSize);
  }

  Offset? getPlatformCellScreenCenter(int row, int col, {Size? overrideSize}) {
    final Size size = overrideSize ?? _viewportSize;
    if (size.isEmpty) return null;
    final _CameraBasis cam = _buildCameraBasis(size);
    final double padY = _pedestalTop + widget.selectedLayer + 0.05;
    final _Vec3 world = _Vec3(
      col - (widget.puzzle.size - 1) / 2.0,
      padY,
      row - (widget.puzzle.depth - 1) / 2.0,
    );
    final _ProjectedPoint? p = cam.project(world);
    return p?.offset;
  }

  _CameraBasis _buildCameraBasis(Size size) {
    final double r = 9.0 / _zoom;
    final double cosP = math.cos(_pitch);
    final double sinP = math.sin(_pitch);
    final double sinY = math.sin(_yaw);
    final double cosY = math.cos(_yaw);

    final _Vec3 target = _Vec3(0, _smoothFocusY, 0);
    final _Vec3 camPos = _Vec3(
      r * cosP * sinY,
      _smoothFocusY + r * sinP,
      r * cosP * cosY,
    );

    final _Vec3 forward = (target - camPos).normalized();
    final _Vec3 worldUp = const _Vec3(0, 1, 0);
    final _Vec3 right = forward.cross(worldUp).normalized();
    final _Vec3 up = right.cross(forward).normalized();

    final double focal = math.min(size.width, size.height) * 1.12;
    return _CameraBasis(
      camPos: camPos,
      forward: forward,
      right: right,
      up: up,
      focal: focal,
      center: Offset(size.width * 0.5, size.height * 0.52),
    );
  }

  void _handleTapUp(TapUpDetails details) {
    if (_viewportSize.isEmpty) return;
    final Offset tap = details.localPosition;
    final _CameraBasis cam = _buildCameraBasis(_viewportSize);
    final int n = widget.puzzle.size;
    final int d = widget.puzzle.depth;
    final double halfSpan = (n - 1) / 2.0;
    final double halfDepthSpan = (d - 1) / 2.0;
    final double padY = _pedestalTop + widget.selectedLayer + 0.05;

    for (int r = 0; r < d; r++) {
      for (int c = 0; c < n; c++) {
        final double cx = c - halfSpan;
        final double cz = r - halfDepthSpan;
        const double h = 0.46;
        final _ProjectedPoint? p0 = cam.project(_Vec3(cx - h, padY, cz - h));
        final _ProjectedPoint? p1 = cam.project(_Vec3(cx + h, padY, cz - h));
        final _ProjectedPoint? p2 = cam.project(_Vec3(cx + h, padY, cz + h));
        final _ProjectedPoint? p3 = cam.project(_Vec3(cx - h, padY, cz + h));
        if (p0 != null && p1 != null && p2 != null && p3 != null) {
          if (_pointInQuad(tap, p0.offset, p1.offset, p2.offset, p3.offset)) {
            widget.onPlatformCellTap(r, c);
            return;
          }
        }
      }
    }

    int? bestR;
    int? bestC;
    double bestDist = 34.0;
    for (int r = 0; r < d; r++) {
      for (int c = 0; c < n; c++) {
        final Offset? center = getPlatformCellScreenCenter(r, c);
        if (center == null) continue;
        final double d = (center - tap).distance;
        if (d < bestDist) {
          bestDist = d;
          bestR = r;
          bestC = c;
        }
      }
    }
    if (bestR != null && bestC != null) {
      widget.onPlatformCellTap(bestR, bestC);
    }
  }

  bool _pointInQuad(Offset p, Offset a, Offset b, Offset c, Offset d) {
    return _pointInTriangle(p, a, b, c) || _pointInTriangle(p, a, c, d);
  }

  bool _pointInTriangle(Offset p, Offset a, Offset b, Offset c) {
    final double d1 = _sign(p, a, b);
    final double d2 = _sign(p, b, c);
    final double d3 = _sign(p, c, a);
    final bool hasNeg = (d1 < 0) || (d2 < 0) || (d3 < 0);
    final bool hasPos = (d1 > 0) || (d2 > 0) || (d3 > 0);
    return !(hasNeg && hasPos);
  }

  double _sign(Offset p1, Offset p2, Offset p3) {
    return (p1.dx - p3.dx) * (p2.dy - p3.dy) -
        (p2.dx - p3.dx) * (p1.dy - p3.dy);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
        final _CameraBasis cam = _buildCameraBasis(_viewportSize);

        Offset shake = Offset.zero;
        if (widget.explosion != null) {
          final double t = widget.explosion!.progress;
          final double amp = (1.0 - t) * 10.0;
          shake = Offset(
            math.sin(t * 58.0) * amp,
            math.cos(t * 47.0) * amp * 0.7,
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (ScaleStartDetails details) {
            _isDragging = true;
            _baseZoom = _zoom;
          },
          onScaleUpdate: (ScaleUpdateDetails details) {
            setState(() {
              if (details.pointerCount >= 2 && details.scale != 1.0) {
                _zoom = (_baseZoom * details.scale).clamp(0.72, 1.65);
              } else {
                _yaw += details.focalPointDelta.dx * 0.01;
                _pitch = (_pitch + details.focalPointDelta.dy * 0.008).clamp(
                  0.12,
                  1.18,
                );
              }
            });
          },
          onScaleEnd: (_) {
            _isDragging = false;
          },
          onTapUp: _handleTapUp,
          child: Transform.translate(
            offset: shake,
            child: CustomPaint(
              size: _viewportSize,
              painter: _VoxelWorldPainter(
                puzzle: widget.puzzle,
                selectedLayer: widget.selectedLayer,
                confirmedLayers: widget.confirmedLayers,
                draftLayers: widget.draftLayers,
                markedLayers: widget.markedLayers,
                workbenchOpen: widget.workbenchOpen,
                explosion: widget.explosion,
                confirmPop: _confirmPop,
                camera: cam,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VoxelWorldPainter extends CustomPainter {
  _VoxelWorldPainter({
    required this.puzzle,
    required this.selectedLayer,
    required this.confirmedLayers,
    required this.draftLayers,
    required this.markedLayers,
    required this.workbenchOpen,
    required this.explosion,
    required this.confirmPop,
    required this.camera,
  });

  final NonogramPuzzle puzzle;
  final int selectedLayer;
  final List<bool> confirmedLayers;
  final List<List<List<OreType?>>> draftLayers;
  final List<List<List<bool>>> markedLayers;
  final bool workbenchOpen;
  final VoxelExplosionState? explosion;
  final double confirmPop;
  final _CameraBasis camera;

  static const double _pedestalTop = 0.44;
  static final _Vec3 _keyLight = const _Vec3(0.55, 0.85, 0.45).normalized();
  static final _Vec3 _rimLight = const _Vec3(-0.65, 0.35, -0.65).normalized();

  @override
  void paint(Canvas canvas, Size size) {
    final Rect fullRect = Offset.zero & size;

    // 1. Dark Studio Radial Backdrop
    final Paint bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.15),
        radius: 0.95,
        colors: <Color>[Color(0xFF23283A), Color(0xFF10131C)],
      ).createShader(fullRect);
    canvas.drawRect(fullRect, bgPaint);

    // 2. Studio Contact Shadow Ellipse under 5x1 showcase plinth
    final _ProjectedPoint? shadowCenter = camera.project(const _Vec3(0, 0, 0));
    if (shadowCenter != null) {
      final double rx = (camera.focal * 3.15 / shadowCenter.depth).clamp(
        48.0,
        size.width * 0.72,
      );
      final double ry = rx * 0.26;
      canvas.drawOval(
        Rect.fromCenter(
          center: shadowCenter.offset + const Offset(0, 10),
          width: rx * 2,
          height: ry * 2,
        ),
        Paint()
          ..color = const Color(0xAA05070C)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }

    // 3. Sleek 5x1 Beveled Slate + Gold-Trimmed Showcase Plinth (zero Z-depth)
    final double baseHalfX = puzzle.size * 0.5 + 0.40;
    final double baseHalfZ = puzzle.depth * 0.5 + 0.52;
    _drawQuads(
      canvas,
      _computeBoxQuads(
        center: const _Vec3(0, 0.12, 0),
        halfExtents: _Vec3(baseHalfX, 0.12, baseHalfZ),
        baseColor: const Color(0xFF1C212E),
        topColor: const Color(0xFF242B3B),
        sideColor: const Color(0xFF151924),
        specularColor: const Color(0xFF475569),
        edgeColor: const Color(0xFF2D3548),
        alpha: 1.0,
      ),
    );
    _drawQuads(
      canvas,
      _computeBoxQuads(
        center: const _Vec3(0, 0.29, 0),
        halfExtents: _Vec3(baseHalfX - 0.16, 0.05, baseHalfZ - 0.14),
        baseColor: const Color(0xFFD4AF37),
        topColor: const Color(0xFFF3D675),
        sideColor: const Color(0xFF9E7B1E),
        specularColor: const Color(0xFFFFFBEB),
        edgeColor: const Color(0xFFFDE68A),
        alpha: 1.0,
      ),
    );
    _drawQuads(
      canvas,
      _computeBoxQuads(
        center: const _Vec3(0, 0.39, 0),
        halfExtents: _Vec3(baseHalfX - 0.30, 0.05, baseHalfZ - 0.28),
        baseColor: const Color(0xFF23293A),
        topColor: const Color(0xFF2B3246),
        sideColor: const Color(0xFF181D2B),
        specularColor: const Color(0xFF64748B),
        edgeColor: const Color(0xFF3B445C),
        alpha: 1.0,
      ),
    );

    // 4. Engraved 1x5 deck track directly on top of upper build deck
    final int n = puzzle.size;
    final int d = puzzle.depth;
    final double halfSpan = (n - 1) / 2.0;
    final double halfDepthSpan = (d - 1) / 2.0;
    _drawDeckGrid(canvas, n, d, halfSpan, halfDepthSpan);

    // 5. Collect depth-sorted atomic draw ops for cubes, empty active pads, and debris
    final List<_DrawOp> ops = <_DrawOp>[];

    for (int y = 0; y < puzzle.height; y++) {
      final bool isConfirmed = confirmedLayers[y];
      final bool isAboveSelected = y > selectedLayer;
      final bool ghosted = workbenchOpen && isAboveSelected && isConfirmed;

      if (isConfirmed) {
        final double alpha = ghosted ? 0.24 : 1.0;
        double dropOffset = 0.0;
        bool shimmer = false;
        if (y == selectedLayer && confirmPop < 1.0) {
          final double eased = Curves.easeOutBack.transform(
            confirmPop.clamp(0.0, 1.0),
          );
          dropOffset = (1.0 - eased) * 0.65;
          shimmer = true;
        }
        for (int r = 0; r < d; r++) {
          for (int c = 0; c < n; c++) {
            final OreType? ore = puzzle.layers[y][r][c];
            if (ore == null) continue;
            final _Vec3 center = _Vec3(
              c - halfSpan,
              _pedestalTop + y + 0.5 + dropOffset,
              r - halfDepthSpan,
            );
            final List<_RenderQuad> quads = _computeVoxelQuads(
              center: center,
              halfSize: 0.47,
              ore: ore,
              alpha: alpha,
              shimmerGold: shimmer,
              drawFlecks: !ghosted,
            );
            if (quads.isEmpty) continue;
            ops.add(
              _DrawOp(
                dist2: (camera.camPos - center).lengthSquared,
                draw: (Canvas c2) => _drawQuads(c2, quads),
              ),
            );
          }
        }
      } else if (y == selectedLayer) {
        final double padY = _pedestalTop + selectedLayer + 0.05;
        for (int r = 0; r < d; r++) {
          for (int c = 0; c < n; c++) {
            final OreType? draftOre = draftLayers[y][r][c];
            if (draftOre != null) {
              final _Vec3 center = _Vec3(
                c - halfSpan,
                _pedestalTop + y + 0.5,
                r - halfDepthSpan,
              );
              final List<_RenderQuad> quads = _computeVoxelQuads(
                center: center,
                halfSize: 0.45,
                ore: draftOre,
                alpha: 0.72,
                shimmerGold: false,
                drawFlecks: true,
                holographicEdge: true,
              );
              if (quads.isEmpty) continue;
              ops.add(
                _DrawOp(
                  dist2: (camera.camPos - center).lengthSquared,
                  draw: (Canvas c2) => _drawQuads(c2, quads),
                ),
              );
            } else {
              final double cx = c - halfSpan;
              final double cz = r - halfDepthSpan;
              const double h = 0.43;
              final double topY = padY + 0.88;
              final _ProjectedPoint? b0 = camera.project(
                _Vec3(cx - h, padY, cz - h),
              );
              final _ProjectedPoint? b1 = camera.project(
                _Vec3(cx + h, padY, cz - h),
              );
              final _ProjectedPoint? b2 = camera.project(
                _Vec3(cx + h, padY, cz + h),
              );
              final _ProjectedPoint? b3 = camera.project(
                _Vec3(cx - h, padY, cz + h),
              );
              final _ProjectedPoint? t0 = camera.project(
                _Vec3(cx - h, topY, cz - h),
              );
              final _ProjectedPoint? t1 = camera.project(
                _Vec3(cx + h, topY, cz - h),
              );
              final _ProjectedPoint? t2 = camera.project(
                _Vec3(cx + h, topY, cz + h),
              );
              final _ProjectedPoint? t3 = camera.project(
                _Vec3(cx - h, topY, cz + h),
              );
              if (b0 == null ||
                  b1 == null ||
                  b2 == null ||
                  b3 == null ||
                  t0 == null ||
                  t1 == null ||
                  t2 == null ||
                  t3 == null) {
                continue;
              }
              final bool isMarked = markedLayers[selectedLayer][r][c];
              final _Vec3 cageCenter = _Vec3(cx, padY + 0.44, cz);
              ops.add(
                _DrawOp(
                  dist2: (camera.camPos - cageCenter).lengthSquared + 0.02,
                  draw: (Canvas c2) => _drawHollowSlotCage(
                    c2,
                    <Offset>[b0.offset, b1.offset, b2.offset, b3.offset],
                    <Offset>[t0.offset, t1.offset, t2.offset, t3.offset],
                    isMarked: isMarked,
                  ),
                ),
              );
            }
          }
        }
      }
    }

    // 6. Explosion TNT & Debris
    if (explosion != null) {
      final double t = explosion!.progress;
      final _Vec3 errCenter = _Vec3(
        explosion!.col - halfSpan,
        _pedestalTop + explosion!.layer + 0.5,
        explosion!.row - halfDepthSpan,
      );
      if (t < 0.24) {
        final bool flash = ((t * 32).floor() % 2) == 0;
        final List<_RenderQuad> quads = _computeBoxQuads(
          center: errCenter,
          halfExtents: _Vec3(0.49 + t * 0.4, 0.49 + t * 0.4, 0.49 + t * 0.4),
          baseColor: flash ? const Color(0xFFEF4444) : const Color(0xFFFFFFFF),
          topColor: flash ? const Color(0xFFFCA5A5) : const Color(0xFFFFFFFF),
          sideColor: flash ? const Color(0xFFB91C1C) : const Color(0xFFE5E7EB),
          specularColor: const Color(0xFFFFFFFF),
          edgeColor: const Color(0xFFFEF08A),
          alpha: 0.95,
        );
        if (quads.isNotEmpty) {
          ops.add(
            _DrawOp(
              dist2: (camera.camPos - errCenter).lengthSquared,
              draw: (Canvas c2) => _drawQuads(c2, quads),
            ),
          );
        }
      } else {
        for (final DebrisParticle p in explosion!.debris) {
          final double dt = (t - 0.24) * 1.15;
          final _Vec3 pos = _Vec3(
            p.origin.x + p.velocity.x * dt,
            p.origin.y + p.velocity.y * dt - 4.9 * dt * dt,
            p.origin.z + p.velocity.z * dt,
          );
          if (pos.y < _pedestalTop) continue;
          final List<_RenderQuad> quads = _computeBoxQuads(
            center: pos,
            halfExtents: _Vec3(p.size, p.size, p.size),
            baseColor: p.color,
            topColor: p.color,
            sideColor: p.color,
            specularColor: const Color(0xFFFFFFFF),
            edgeColor: const Color(0xFF111827),
            alpha: (1.0 - t).clamp(0.0, 1.0),
          );
          if (quads.isNotEmpty) {
            ops.add(
              _DrawOp(
                dist2: (camera.camPos - pos).lengthSquared,
                draw: (Canvas c2) => _drawQuads(c2, quads),
              ),
            );
          }
        }
      }
    }

    // Painter's algorithm back-to-front per voxel cube / pad / debris block
    ops.sort((_DrawOp a, _DrawOp b) => b.dist2.compareTo(a.dist2));
    for (final _DrawOp op in ops) {
      op.draw(canvas);
    }

    // 7. Shockwave & Crimson Vignette on explosion
    if (explosion != null) {
      final double t = explosion!.progress;
      final _Vec3 errCenter = _Vec3(
        explosion!.col - halfSpan,
        _pedestalTop + explosion!.layer + 0.5,
        explosion!.row - halfDepthSpan,
      );
      final _ProjectedPoint? p = camera.project(errCenter);
      if (p != null && t >= 0.22) {
        final double waveT = ((t - 0.22) / 0.78).clamp(0.0, 1.0);
        canvas.drawCircle(
          p.offset,
          18.0 + waveT * 150.0,
          Paint()
            ..color = Color.lerp(
              const Color(0xFFF97316),
              const Color(0x00EF4444),
              waveT,
            )!
            ..style = PaintingStyle.stroke
            ..strokeWidth = (1.0 - waveT) * 7.0,
        );
      }
      if (t < 0.5) {
        canvas.drawRect(
          fullRect,
          Paint()..color = Color.fromRGBO(239, 68, 68, (0.5 - t) * 0.34),
        );
      }
    }
  }

  void _drawDeckGrid(
    Canvas canvas,
    int n,
    int d,
    double halfSpan,
    double halfDepthSpan,
  ) {
    const double deckY = _pedestalTop + 0.005;
    final Paint deckGrid = Paint()
      ..color = const Color(0x5594A3B8)
      ..strokeWidth = 1.1;

    final double minX = -halfSpan - 0.5;
    final double maxX = halfSpan + 0.5;
    final double minZ = -halfDepthSpan - 0.5;
    final double maxZ = halfDepthSpan + 0.5;

    for (int i = 0; i <= n; i++) {
      final double x = minX + i;
      final _ProjectedPoint? a = camera.project(_Vec3(x, deckY, minZ));
      final _ProjectedPoint? b = camera.project(_Vec3(x, deckY, maxZ));
      if (a != null && b != null) {
        canvas.drawLine(a.offset, b.offset, deckGrid);
      }
    }
    for (int j = 0; j <= d; j++) {
      final double z = minZ + j;
      final _ProjectedPoint? c = camera.project(_Vec3(minX, deckY, z));
      final _ProjectedPoint? e = camera.project(_Vec3(maxX, deckY, z));
      if (c != null && e != null) {
        canvas.drawLine(c.offset, e.offset, deckGrid);
      }
    }
  }

  void _drawHollowSlotCage(
    Canvas canvas,
    List<Offset> b,
    List<Offset> t, {
    required bool isMarked,
  }) {
    final Path floor = Path()
      ..moveTo(b[0].dx, b[0].dy)
      ..lineTo(b[1].dx, b[1].dy)
      ..lineTo(b[2].dx, b[2].dy)
      ..lineTo(b[3].dx, b[3].dy)
      ..close();

    canvas.drawPath(
      floor,
      Paint()
        ..color = isMarked ? const Color(0x2CF59E0B) : const Color(0x1C38BDF8),
    );

    final Paint wire = Paint()
      ..color = isMarked ? const Color(0xAAF59E0B) : const Color(0x7838BDF8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05;

    canvas.drawPath(floor, wire);

    final Path topLoop = Path()
      ..moveTo(t[0].dx, t[0].dy)
      ..lineTo(t[1].dx, t[1].dy)
      ..lineTo(t[2].dx, t[2].dy)
      ..lineTo(t[3].dx, t[3].dy)
      ..close();
    canvas.drawPath(
      topLoop,
      Paint()
        ..color = isMarked ? const Color(0x66F59E0B) : const Color(0x4838BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    final Paint pillar = Paint()
      ..color = isMarked ? const Color(0x66F59E0B) : const Color(0x4438BDF8)
      ..strokeWidth = 0.85;
    for (int i = 0; i < 4; i++) {
      canvas.drawLine(b[i], t[i], pillar);
    }

    if (isMarked) {
      canvas.drawLine(
        b[0],
        b[2],
        Paint()
          ..color = const Color(0xDDF59E0B)
          ..strokeWidth = 1.7,
      );
      canvas.drawLine(
        b[1],
        b[3],
        Paint()
          ..color = const Color(0xDDF59E0B)
          ..strokeWidth = 1.7,
      );
    }
  }

  void _drawQuads(Canvas canvas, List<_RenderQuad> quads) {
    for (final _RenderQuad item in quads) {
      final Path path = Path()
        ..moveTo(item.pts[0].dx, item.pts[0].dy)
        ..lineTo(item.pts[1].dx, item.pts[1].dy)
        ..lineTo(item.pts[2].dx, item.pts[2].dy)
        ..lineTo(item.pts[3].dx, item.pts[3].dy)
        ..close();

      canvas.drawPath(path, Paint()..color = item.fillColor);
      canvas.drawPath(
        path,
        Paint()
          ..color = item.edgeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = item.edgeWidth,
      );

      if (item.fleckColor != null) {
        final Offset c = (item.pts[0] + item.pts[2]) * 0.5;
        final Offset dx = (item.pts[1] - item.pts[0]) * 0.16;
        final Offset dy = (item.pts[3] - item.pts[0]) * 0.16;
        final Paint fleckPaint = Paint()..color = item.fleckColor!;
        canvas.drawCircle(c - dx - dy * 0.4, 1.8, fleckPaint);
        canvas.drawCircle(c + dx * 0.8 + dy * 0.7, 1.5, fleckPaint);
      }
    }
  }

  List<_RenderQuad> _computeVoxelQuads({
    required _Vec3 center,
    required double halfSize,
    required OreType ore,
    required double alpha,
    required bool shimmerGold,
    required bool drawFlecks,
    bool holographicEdge = false,
  }) {
    return _computeBoxQuads(
      center: center,
      halfExtents: _Vec3(halfSize, halfSize, halfSize),
      baseColor: ore.baseColor,
      topColor: ore.topColor,
      sideColor: ore.sideColor,
      specularColor: ore.specularColor,
      edgeColor: shimmerGold
          ? const Color(0xFFFDE047)
          : holographicEdge
          ? ore.topColor
          : ore.darkColor,
      alpha: alpha,
      edgeWidth: shimmerGold || holographicEdge ? 1.6 : 0.9,
      fleckColor: drawFlecks
          ? ore.veinColor.withValues(alpha: alpha * 0.85)
          : null,
    );
  }

  List<_RenderQuad> _computeBoxQuads({
    required _Vec3 center,
    required _Vec3 halfExtents,
    required Color baseColor,
    required Color topColor,
    required Color sideColor,
    required Color specularColor,
    required Color edgeColor,
    required double alpha,
    double edgeWidth = 0.9,
    Color? fleckColor,
  }) {
    final double hx = halfExtents.x;
    final double hy = halfExtents.y;
    final double hz = halfExtents.z;

    final List<_Vec3> v = <_Vec3>[
      _Vec3(center.x - hx, center.y - hy, center.z - hz), // 0
      _Vec3(center.x + hx, center.y - hy, center.z - hz), // 1
      _Vec3(center.x + hx, center.y + hy, center.z - hz), // 2
      _Vec3(center.x - hx, center.y + hy, center.z - hz), // 3
      _Vec3(center.x - hx, center.y - hy, center.z + hz), // 4
      _Vec3(center.x + hx, center.y - hy, center.z + hz), // 5
      _Vec3(center.x + hx, center.y + hy, center.z + hz), // 6
      _Vec3(center.x - hx, center.y + hy, center.z + hz), // 7
    ];

    const List<List<int>> faceIndices = <List<int>>[
      <int>[3, 2, 6, 7], // +Y top
      <int>[0, 4, 5, 1], // -Y bottom
      <int>[4, 5, 6, 7], // +Z front
      <int>[1, 0, 3, 2], // -Z back
      <int>[5, 1, 2, 6], // +X right
      <int>[0, 4, 7, 3], // -X left
    ];

    const List<_Vec3> normals = <_Vec3>[
      _Vec3(0, 1, 0),
      _Vec3(0, -1, 0),
      _Vec3(0, 0, 1),
      _Vec3(0, 0, -1),
      _Vec3(1, 0, 0),
      _Vec3(-1, 0, 0),
    ];

    final List<_RenderQuad> quads = <_RenderQuad>[];
    for (int f = 0; f < 6; f++) {
      final List<int> idx = faceIndices[f];
      final _Vec3 n = normals[f];
      final _Vec3 faceCenter =
          (v[idx[0]] + v[idx[1]] + v[idx[2]] + v[idx[3]]) * 0.25;
      final _Vec3 toCam = camera.camPos - faceCenter;
      if (toCam.dot(n) <= 0) continue;

      final _ProjectedPoint? p0 = camera.project(v[idx[0]]);
      final _ProjectedPoint? p1 = camera.project(v[idx[1]]);
      final _ProjectedPoint? p2 = camera.project(v[idx[2]]);
      final _ProjectedPoint? p3 = camera.project(v[idx[3]]);
      if (p0 == null || p1 == null || p2 == null || p3 == null) continue;

      final double keyDot = math.max(0.0, n.dot(_keyLight));
      final double rimDot = math.max(0.0, n.dot(_rimLight));
      final _Vec3 halfVec = (_keyLight + toCam.normalized()).normalized();
      final double spec = math
          .pow(math.max(0.0, n.dot(halfVec)), 18)
          .toDouble();

      Color raw = f == 0 ? topColor : (f >= 4 ? sideColor : baseColor);
      raw = Color.lerp(raw, const Color(0xFF0B101D), (1.0 - keyDot) * 0.36)!;
      raw = Color.lerp(raw, const Color(0xFF93C5FD), rimDot * 0.16)!;
      raw = Color.lerp(raw, specularColor, spec * 0.38)!;

      quads.add(
        _RenderQuad(
          pts: <Offset>[p0.offset, p1.offset, p2.offset, p3.offset],
          fillColor: raw.withValues(alpha: alpha),
          edgeColor: edgeColor.withValues(alpha: alpha),
          edgeWidth: edgeWidth,
          fleckColor: f != 1 ? fleckColor : null,
        ),
      );
    }
    return quads;
  }

  @override
  bool shouldRepaint(covariant _VoxelWorldPainter oldDelegate) => true;
}

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _Vec3 operator +(_Vec3 o) => _Vec3(x + o.x, y + o.y, z + o.z);
  _Vec3 operator -(_Vec3 o) => _Vec3(x - o.x, y - o.y, z - o.z);
  _Vec3 operator *(double s) => _Vec3(x * s, y * s, z * s);

  double dot(_Vec3 o) => x * o.x + y * o.y + z * o.z;

  _Vec3 cross(_Vec3 o) =>
      _Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get lengthSquared => x * x + y * y + z * z;

  _Vec3 normalized() {
    final double len = math.sqrt(lengthSquared);
    if (len < 1e-6) return const _Vec3(0, 0, 1);
    return _Vec3(x / len, y / len, z / len);
  }
}

class _CameraBasis {
  const _CameraBasis({
    required this.camPos,
    required this.forward,
    required this.right,
    required this.up,
    required this.focal,
    required this.center,
  });

  final _Vec3 camPos;
  final _Vec3 forward;
  final _Vec3 right;
  final _Vec3 up;
  final double focal;
  final Offset center;

  _ProjectedPoint? project(_Vec3 world) {
    final _Vec3 d = world - camPos;
    final double z = d.dot(forward);
    if (z <= 0.15) return null;
    final double x = d.dot(right);
    final double y = d.dot(up);
    return _ProjectedPoint(
      offset: Offset(center.dx + (x * focal) / z, center.dy - (y * focal) / z),
      depth: z,
    );
  }
}

class _ProjectedPoint {
  const _ProjectedPoint({required this.offset, required this.depth});

  final Offset offset;
  final double depth;
}

class _RenderQuad {
  const _RenderQuad({
    required this.pts,
    required this.fillColor,
    required this.edgeColor,
    required this.edgeWidth,
    this.fleckColor,
  });

  final List<Offset> pts;
  final Color fillColor;
  final Color edgeColor;
  final double edgeWidth;
  final Color? fleckColor;
}

class _DrawOp {
  const _DrawOp({required this.dist2, required this.draw});

  final double dist2;
  final void Function(Canvas canvas) draw;
}
