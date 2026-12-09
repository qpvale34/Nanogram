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
    required this.layer,
    required this.row,
    required this.col,
    required this.attemptedOre,
    required this.expectedOre,
    required this.progress,
    required this.particles,
  });

  final int layer;
  final int row;
  final int col;
  final OreType? attemptedOre;
  final OreType? expectedOre;
  final double progress;
  final List<DebrisParticle> particles;

  static VoxelExplosionState create({
    required int layer,
    required int row,
    required int col,
    required OreType? attemptedOre,
    required OreType? expectedOre,
    required double progress,
  }) {
    final math.Random rng = math.Random(layer * 53 + row * 31 + col * 17 + 42);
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
      layer: layer,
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
      layer: layer,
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
    required this.activeLayer,
    required this.placedLayers,
    required this.markedLayers,
    required this.selectedOre,
    required this.explosion,
    required this.lastPlacedLayer,
    required this.lastPlacedRow,
    required this.lastPlacedCol,
    required this.placeAnimTick,
    required this.firstPersonMode,
    required this.onCellTap,
  });

  final NonogramPuzzle puzzle;
  final int activeLayer;
  final List<List<List<OreType?>>> placedLayers;
  final List<List<List<bool>>> markedLayers;
  final OreType? selectedOre; // null means 'X' barrier marker
  final VoxelExplosionState? explosion;
  final int? lastPlacedLayer;
  final int? lastPlacedRow;
  final int? lastPlacedCol;
  final int placeAnimTick;
  final bool firstPersonMode;
  final void Function(int row, int col) onCellTap;

  @override
  State<VoxelCanvas3D> createState() => VoxelCanvas3DState();
}

class VoxelCanvas3DState extends State<VoxelCanvas3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loopController;
  DateTime _lastTick = DateTime.now();

  double _charX = 0.0;
  double _charZ = 6.2;
  double _charYaw = 0.0;
  double _walkForward = 0.0;
  double _walkStrafe = 0.0;
  double _walkPhase = 0.0;

  double _orbitYaw = 0.0;
  double _pitch = -0.38;
  double _zoom = 1.0;

  double _smoothLayerY = 0.55;

  int? _aimRow;
  int? _aimCol;

  int _lastSeenAnimTick = -1;
  double _placePop = 1.0;

  Size _lastSize = const Size(400, 600);

  @override
  void initState() {
    super.initState();
    _smoothLayerY = widget.activeLayer + 0.55;
    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(_onFrame);
    _loopController.repeat();
  }

  @override
  void dispose() {
    _loopController.dispose();
    super.dispose();
  }

  void setWalkInput(double forward, double strafe) {
    _walkForward = forward.clamp(-1.0, 1.0);
    _walkStrafe = strafe.clamp(-1.0, 1.0);
  }

  void nudgeOrbit(double deltaRadians) {
    setState(() {
      _orbitYaw += deltaRadians;
    });
  }

  void resetCamera() {
    setState(() {
      _charX = 0.0;
      _charZ = 6.2;
      _charYaw = 0.0;
      _orbitYaw = 0.0;
      _pitch = -0.38;
      _zoom = 1.0;
    });
  }

  Offset? getActiveCellScreenCenter(int row, int col, {Size? overrideSize}) {
    final Size sz = overrideSize ?? _lastSize;
    if (sz.width <= 0 || sz.height <= 0) return null;
    final _CameraBasis cam = _computeCamera();
    final _Vec3 center = _cellWorldCenter(widget.activeLayer, row, col);
    return _projectPoint(center, cam, sz);
  }

  void _onFrame() {
    final DateTime now = DateTime.now();
    final double dt = (now.difference(_lastTick).inMicroseconds / 1000000.0)
        .clamp(0.0, 0.05);
    _lastTick = now;

    if (widget.placeAnimTick != _lastSeenAnimTick) {
      _lastSeenAnimTick = widget.placeAnimTick;
      _placePop = 0.0;
    }
    if (_placePop < 1.0) {
      _placePop = (_placePop + dt * 5.0).clamp(0.0, 1.0);
    }

    final double targetLayerY = widget.activeLayer + 0.55;
    _smoothLayerY +=
        (targetLayerY - _smoothLayerY) * (dt * 7.5).clamp(0.0, 1.0);

    if (_walkForward.abs() > 0.02 || _walkStrafe.abs() > 0.02) {
      const double speed = 4.2;
      final double moveYaw = _orbitYaw;
      final double fwdX = math.sin(moveYaw);
      final double fwdZ = -math.cos(moveYaw);
      final double rightX = math.cos(moveYaw);
      final double rightZ = math.sin(moveYaw);

      final double vx = fwdX * _walkForward + rightX * _walkStrafe;
      final double vz = fwdZ * _walkForward + rightZ * _walkStrafe;
      final double len = math.sqrt(vx * vx + vz * vz);
      if (len > 0.001) {
        final double nx = vx / len;
        final double nz = vz / len;
        _charX += nx * speed * dt;
        _charZ += nz * speed * dt;
        _charYaw = math.atan2(nx, -nz);
        _walkPhase += dt * 9.5;
      }

      final double r = math.sqrt(_charX * _charX + _charZ * _charZ);
      if (r < 3.65 && r > 0.0001) {
        _charX = (_charX / r) * 3.65;
        _charZ = (_charZ / r) * 3.65;
      } else if (r > 9.2) {
        _charX = (_charX / r) * 9.2;
        _charZ = (_charZ / r) * 9.2;
      }
    } else {
      _walkPhase = 0.0;
    }

    if (mounted) {
      setState(() {});
    }
  }

  _Vec3 _cellWorldCenter(int layer, int row, int col) {
    final int size = widget.puzzle.size;
    final double half = (size - 1) / 2.0;
    final double x = (col - half) * 1.0;
    final double z = (row - half) * 1.0;
    final double y = layer + 0.5;
    return _Vec3(x, y, z);
  }

  _CameraBasis _computeCamera() {
    if (widget.firstPersonMode) {
      final double bob = math.sin(_walkPhase * 2.0).abs() * 0.06;
      final _Vec3 camPos = _Vec3(_charX, 1.65 + bob, _charZ);
      final double yaw = _orbitYaw;
      final double cp = math.cos(_pitch);
      final _Vec3 forward = _Vec3(
        math.sin(yaw) * cp,
        math.sin(_pitch),
        -math.cos(yaw) * cp,
      ).normalized();
      final _Vec3 right = forward.cross(const _Vec3(0, 1, 0)).normalized();
      final _Vec3 up = right.cross(forward).normalized();
      return _CameraBasis(pos: camPos, forward: forward, right: right, up: up);
    } else {
      final double dist = 3.2 / _zoom.clamp(0.65, 1.75);
      final double camX = _charX - math.sin(_orbitYaw) * dist;
      final double camZ = _charZ + math.cos(_orbitYaw) * dist;
      final double camY = _smoothLayerY * 0.65 + 3.0;
      final _Vec3 camPos = _Vec3(camX, camY, camZ);

      final _Vec3 lookTarget = _Vec3(0.0, _smoothLayerY, 0.0);
      final _Vec3 baseForward = (lookTarget - camPos).normalized();
      final double tilt = _pitch + 0.38;
      final _Vec3 right = baseForward.cross(const _Vec3(0, 1, 0)).normalized();
      final _Vec3 up0 = right.cross(baseForward).normalized();
      final _Vec3 forward =
          (baseForward * math.cos(tilt) + up0 * math.sin(tilt)).normalized();
      final _Vec3 up = right.cross(forward).normalized();
      return _CameraBasis(pos: camPos, forward: forward, right: right, up: up);
    }
  }

  Offset? _projectPoint(_Vec3 world, _CameraBasis cam, Size size) {
    final _Vec3 rel = world - cam.pos;
    final double vz = rel.dot(cam.forward);
    if (vz < 0.35) return null;
    final double vx = rel.dot(cam.right);
    final double vy = rel.dot(cam.up);
    final double focal = math.min(size.width, size.height) * 0.92 * _zoom;
    final double sx = size.width * 0.5 + (vx / vz) * focal;
    final double sy = size.height * 0.48 - (vy / vz) * focal;
    return Offset(sx, sy);
  }

  _ProjectedPoint? _projectPointWithDepth(
    _Vec3 world,
    _CameraBasis cam,
    Size size,
  ) {
    final _Vec3 rel = world - cam.pos;
    final double vz = rel.dot(cam.forward);
    if (vz < 0.35) return null;
    final double vx = rel.dot(cam.right);
    final double vy = rel.dot(cam.up);
    final double focal = math.min(size.width, size.height) * 0.92 * _zoom;
    final double sx = size.width * 0.5 + (vx / vz) * focal;
    final double sy = size.height * 0.48 - (vy / vz) * focal;
    return _ProjectedPoint(Offset(sx, sy), vz);
  }

  void _handleTapUp(TapUpDetails details) {
    final Offset tap = details.localPosition;
    final _CameraBasis cam = _computeCamera();
    final int size = widget.puzzle.size;
    final int layer = widget.activeLayer;

    int? hitRow;
    int? hitCol;
    double bestDist2 = double.infinity;

    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        final _Vec3 center = _cellWorldCenter(layer, r, c);
        final double yTop = center.y + 0.5;
        final List<Offset?> corners = <Offset?>[
          _projectPoint(
            _Vec3(center.x - 0.5, yTop, center.z - 0.5),
            cam,
            _lastSize,
          ),
          _projectPoint(
            _Vec3(center.x + 0.5, yTop, center.z - 0.5),
            cam,
            _lastSize,
          ),
          _projectPoint(
            _Vec3(center.x + 0.5, yTop, center.z + 0.5),
            cam,
            _lastSize,
          ),
          _projectPoint(
            _Vec3(center.x - 0.5, yTop, center.z + 0.5),
            cam,
            _lastSize,
          ),
        ];
        if (corners.any((Offset? p) => p == null)) continue;
        final List<Offset> poly = corners.cast<Offset>();
        if (_pointInQuad(tap, poly)) {
          final Offset? c2d = _projectPoint(
            _Vec3(center.x, yTop, center.z),
            cam,
            _lastSize,
          );
          final double d2 = c2d == null ? 0.0 : (tap - c2d).distanceSquared;
          if (d2 < bestDist2) {
            bestDist2 = d2;
            hitRow = r;
            hitCol = c;
          }
        }
      }
    }

    if (hitRow == null) {
      double minDist = 36.0;
      for (int r = 0; r < size; r++) {
        for (int c = 0; c < size; c++) {
          final _Vec3 center = _cellWorldCenter(layer, r, c);
          final Offset? p = _projectPoint(center, cam, _lastSize);
          if (p == null) continue;
          final double d = (tap - p).distance;
          if (d < minDist) {
            minDist = d;
            hitRow = r;
            hitCol = c;
          }
        }
      }
    }

    if (hitRow != null && hitCol != null) {
      setState(() {
        _aimRow = hitRow;
        _aimCol = hitCol;
      });
      widget.onCellTap(hitRow, hitCol);
    }
  }

  bool _pointInQuad(Offset p, List<Offset> q) {
    bool? sign;
    for (int i = 0; i < 4; i++) {
      final Offset a = q[i];
      final Offset b = q[(i + 1) % 4];
      final double cross =
          (b.dx - a.dx) * (p.dy - a.dy) - (b.dy - a.dy) * (p.dx - a.dx);
      if (cross.abs() < 1e-6) continue;
      final bool pos = cross > 0;
      if (sign == null) {
        sign = pos;
      } else if (sign != pos) {
        return false;
      }
    }
    return sign != null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _lastSize = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleUpdate: (ScaleUpdateDetails details) {
            setState(() {
              _orbitYaw += details.focalPointDelta.dx * 0.008;
              _pitch = (_pitch - details.focalPointDelta.dy * 0.006).clamp(
                -1.10,
                -0.05,
              );
              if (details.scale != 1.0) {
                _zoom = (_zoom * (1.0 + (details.scale - 1.0) * 0.08)).clamp(
                  0.65,
                  1.75,
                );
              }
            });
          },
          onTapUp: _handleTapUp,
          child: CustomPaint(
            size: _lastSize,
            painter: _VoxelWorldPainter(
              puzzle: widget.puzzle,
              activeLayer: widget.activeLayer,
              placedLayers: widget.placedLayers,
              markedLayers: widget.markedLayers,
              explosion: widget.explosion,
              lastPlacedLayer: widget.lastPlacedLayer,
              lastPlacedRow: widget.lastPlacedRow,
              lastPlacedCol: widget.lastPlacedCol,
              placePop: _placePop,
              firstPersonMode: widget.firstPersonMode,
              charX: _charX,
              charZ: _charZ,
              charYaw: _charYaw,
              walkPhase: _walkPhase,
              aimRow: _aimRow,
              aimCol: _aimCol,
              cam: _computeCamera(),
              projectPoint: _projectPoint,
              projectPointWithDepth: _projectPointWithDepth,
              cellWorldCenter: _cellWorldCenter,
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
    required this.activeLayer,
    required this.placedLayers,
    required this.markedLayers,
    required this.explosion,
    required this.lastPlacedLayer,
    required this.lastPlacedRow,
    required this.lastPlacedCol,
    required this.placePop,
    required this.firstPersonMode,
    required this.charX,
    required this.charZ,
    required this.charYaw,
    required this.walkPhase,
    required this.aimRow,
    required this.aimCol,
    required this.cam,
    required this.projectPoint,
    required this.projectPointWithDepth,
    required this.cellWorldCenter,
  });

  final NonogramPuzzle puzzle;
  final int activeLayer;
  final List<List<List<OreType?>>> placedLayers;
  final List<List<List<bool>>> markedLayers;
  final VoxelExplosionState? explosion;
  final int? lastPlacedLayer;
  final int? lastPlacedRow;
  final int? lastPlacedCol;
  final double placePop;
  final bool firstPersonMode;
  final double charX;
  final double charZ;
  final double charYaw;
  final double walkPhase;
  final int? aimRow;
  final int? aimCol;
  final _CameraBasis cam;
  final Offset? Function(_Vec3, _CameraBasis, Size) projectPoint;
  final _ProjectedPoint? Function(_Vec3, _CameraBasis, Size)
  projectPointWithDepth;
  final _Vec3 Function(int, int, int) cellWorldCenter;

  @override
  void paint(Canvas canvas, Size size) {
    _paintSky(canvas, size);

    final List<_RenderItem> items = <_RenderItem>[];

    // 1) Courtyard floor tiles (y = 0.0)
    for (int gx = -8; gx <= 8; gx += 2) {
      for (int gz = -8; gz <= 8; gz += 2) {
        final _Vec3 center = _Vec3(gx.toDouble(), 0.0, gz.toDouble());
        final _ProjectedPoint? proj = projectPointWithDepth(center, cam, size);
        if (proj == null) continue;
        final bool isCobble = gx.abs() <= 3 && gz.abs() <= 3;
        final bool alt = ((gx + gz) ~/ 2) % 2 == 0;
        final Color c = isCobble
            ? (alt ? const Color(0xFF475569) : const Color(0xFF334155))
            : (alt ? const Color(0xFF15803D) : const Color(0xFF166534));
        items.add(
          _RenderItem(
            depth: proj.depth + 2.0,
            draw: () =>
                _drawFloorTile(canvas, size, gx.toDouble(), gz.toDouble(), c),
          ),
        );
      }
    }

    // 2) 4 corner stone pillars with glowing amber lanterns
    const List<List<double>> pillars = <List<double>>[
      <double>[-5.4, -5.4],
      <double>[5.4, -5.4],
      <double>[-5.4, 5.4],
      <double>[5.4, 5.4],
    ];
    for (final List<double> p in pillars) {
      for (int h = 0; h < 3; h++) {
        _addVoxelItem(
          items,
          canvas,
          size,
          _Vec3(p[0], h + 0.5, p[1]),
          0.9,
          0.9,
          0.9,
          h == 2 ? const Color(0xFFF59E0B) : const Color(0xFF64748B),
          h == 2 ? const Color(0xFFFDE68A) : const Color(0xFF94A3B8),
          h == 2 ? const Color(0xFFD97706) : const Color(0xFF475569),
        );
      }
    }

    // 3) 4 voxel trees
    const List<List<double>> trees = <List<double>>[
      <double>[-7.8, -7.8],
      <double>[7.8, -7.8],
      <double>[-7.8, 7.8],
      <double>[7.8, 7.8],
    ];
    for (final List<double> t in trees) {
      for (int h = 0; h < 2; h++) {
        _addVoxelItem(
          items,
          canvas,
          size,
          _Vec3(t[0], h + 0.5, t[1]),
          0.6,
          1.0,
          0.6,
          const Color(0xFF78350F),
          const Color(0xFF92400E),
          const Color(0xFF451A03),
        );
      }
      _addVoxelItem(
        items,
        canvas,
        size,
        _Vec3(t[0], 2.5, t[1]),
        1.8,
        1.4,
        1.8,
        const Color(0xFF15803D),
        const Color(0xFF22C55E),
        const Color(0xFF14532D),
      );
    }

    // 4) 360° perimeter low stone wall
    for (int i = -9; i <= 9; i += 2) {
      _addVoxelItem(
        items,
        canvas,
        size,
        _Vec3(i.toDouble(), 0.45, -9.6),
        1.9,
        0.9,
        0.6,
        const Color(0xFF475569),
        const Color(0xFF64748B),
        const Color(0xFF334155),
      );
      _addVoxelItem(
        items,
        canvas,
        size,
        _Vec3(i.toDouble(), 0.45, 9.6),
        1.9,
        0.9,
        0.6,
        const Color(0xFF475569),
        const Color(0xFF64748B),
        const Color(0xFF334155),
      );
      _addVoxelItem(
        items,
        canvas,
        size,
        _Vec3(-9.6, 0.45, i.toDouble()),
        0.6,
        0.9,
        1.9,
        const Color(0xFF475569),
        const Color(0xFF64748B),
        const Color(0xFF334155),
      );
      _addVoxelItem(
        items,
        canvas,
        size,
        _Vec3(9.6, 0.45, i.toDouble()),
        0.6,
        0.9,
        1.9,
        const Color(0xFF475569),
        const Color(0xFF64748B),
        const Color(0xFF334155),
      );
    }

    // 5) Bottom-up 3D sculpture (layers 0..activeLayer)
    final int gridSize = puzzle.size;
    for (int y = 0; y <= activeLayer && y < puzzle.height; y++) {
      final bool isActive = y == activeLayer;
      for (int r = 0; r < gridSize; r++) {
        for (int c = 0; c < gridSize; c++) {
          final OreType? placed = placedLayers[y][r][c];
          final bool marked = markedLayers[y][r][c];
          final _Vec3 center = cellWorldCenter(y, r, c);

          if (placed != null) {
            final bool isPopping =
                y == lastPlacedLayer &&
                r == lastPlacedRow &&
                c == lastPlacedCol &&
                placePop < 1.0;
            final double s = isPopping ? (0.4 + 0.6 * placePop) : 0.96;
            _addVoxelItem(
              items,
              canvas,
              size,
              center,
              s,
              s,
              s,
              placed.baseColor,
              placed.topColor,
              placed.sideColor,
              highlight: isActive,
            );
          } else if (isActive) {
            final bool isAimed = aimRow == r && aimCol == c;
            _addActivePadItem(
              items,
              canvas,
              size,
              center,
              marked: marked,
              aimed: isAimed,
            );
          }
        }
      }
    }

    // 6) Animated blocky Minecraft builder character (3rd-person only)
    if (!firstPersonMode) {
      _addCharacterItems(items, canvas, size);
    }

    // 7) 3D TNT explosion
    if (explosion != null) {
      _addExplosionItems(items, canvas, size, explosion!);
    }

    items.sort((_RenderItem a, _RenderItem b) => b.depth.compareTo(a.depth));
    for (final _RenderItem item in items) {
      item.draw();
    }

    // 8) 3D floating row/col clues anchored to activeLayer
    _paintActiveLayerClues(canvas, size);
  }

  void _paintSky(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Color(0xFF0F172A),
          Color(0xFF1E3A5F),
          Color(0xFF38BDF8),
        ],
        stops: <double>[0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, skyPaint);

    final Offset sunPos = Offset(size.width * 0.82, size.height * 0.14);
    canvas.drawRect(
      Rect.fromCenter(center: sunPos, width: 34, height: 34),
      Paint()..color = const Color(0xFFFDE047),
    );
  }

  void _drawFloorTile(
    Canvas canvas,
    Size size,
    double gx,
    double gz,
    Color color,
  ) {
    final List<Offset?> pts = <Offset?>[
      projectPoint(_Vec3(gx - 1.0, 0.0, gz - 1.0), cam, size),
      projectPoint(_Vec3(gx + 1.0, 0.0, gz - 1.0), cam, size),
      projectPoint(_Vec3(gx + 1.0, 0.0, gz + 1.0), cam, size),
      projectPoint(_Vec3(gx - 1.0, 0.0, gz + 1.0), cam, size),
    ];
    if (pts.any((Offset? p) => p == null)) return;
    final Path path = Path()
      ..moveTo(pts[0]!.dx, pts[0]!.dy)
      ..lineTo(pts[1]!.dx, pts[1]!.dy)
      ..lineTo(pts[2]!.dx, pts[2]!.dy)
      ..lineTo(pts[3]!.dx, pts[3]!.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  void _addVoxelItem(
    List<_RenderItem> items,
    Canvas canvas,
    Size size,
    _Vec3 center,
    double sx,
    double sy,
    double sz,
    Color frontColor,
    Color topColor,
    Color sideColor, {
    bool highlight = false,
  }) {
    final _ProjectedPoint? proj = projectPointWithDepth(center, cam, size);
    if (proj == null) return;
    items.add(
      _RenderItem(
        depth: proj.depth,
        draw: () => _drawCube(
          canvas,
          size,
          center,
          sx,
          sy,
          sz,
          frontColor,
          topColor,
          sideColor,
          highlight: highlight,
        ),
      ),
    );
  }

  void _drawCube(
    Canvas canvas,
    Size size,
    _Vec3 center,
    double sx,
    double sy,
    double sz,
    Color frontColor,
    Color topColor,
    Color sideColor, {
    bool highlight = false,
  }) {
    final double hx = sx * 0.5;
    final double hy = sy * 0.5;
    final double hz = sz * 0.5;

    final List<_Vec3> v = <_Vec3>[
      _Vec3(center.x - hx, center.y - hy, center.z - hz),
      _Vec3(center.x + hx, center.y - hy, center.z - hz),
      _Vec3(center.x + hx, center.y + hy, center.z - hz),
      _Vec3(center.x - hx, center.y + hy, center.z - hz),
      _Vec3(center.x - hx, center.y - hy, center.z + hz),
      _Vec3(center.x + hx, center.y - hy, center.z + hz),
      _Vec3(center.x + hx, center.y + hy, center.z + hz),
      _Vec3(center.x - hx, center.y + hy, center.z + hz),
    ];

    final List<Offset?> p = v
        .map((_Vec3 pt) => projectPoint(pt, cam, size))
        .toList();

    void drawFace(List<int> idx, Color c) {
      if (idx.any((int i) => p[i] == null)) return;
      final Path path = Path()
        ..moveTo(p[idx[0]]!.dx, p[idx[0]]!.dy)
        ..lineTo(p[idx[1]]!.dx, p[idx[1]]!.dy)
        ..lineTo(p[idx[2]]!.dx, p[idx[2]]!.dy)
        ..lineTo(p[idx[3]]!.dx, p[idx[3]]!.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = c);
      canvas.drawPath(
        path,
        Paint()
          ..color = highlight
              ? Colors.white.withValues(alpha: 0.35)
              : Colors.black.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = highlight ? 1.2 : 0.8,
      );
    }

    if (cam.pos.z < center.z) {
      drawFace(<int>[0, 1, 2, 3], frontColor);
    } else {
      drawFace(<int>[4, 5, 6, 7], frontColor);
    }
    if (cam.pos.x < center.x) {
      drawFace(<int>[0, 3, 7, 4], sideColor);
    } else {
      drawFace(<int>[1, 2, 6, 5], sideColor);
    }
    if (cam.pos.y > center.y) {
      drawFace(<int>[3, 2, 6, 7], topColor);
    }
  }

  void _addActivePadItem(
    List<_RenderItem> items,
    Canvas canvas,
    Size size,
    _Vec3 center, {
    required bool marked,
    required bool aimed,
  }) {
    final _ProjectedPoint? proj = projectPointWithDepth(center, cam, size);
    if (proj == null) return;
    items.add(
      _RenderItem(
        depth: proj.depth,
        draw: () =>
            _drawActivePad(canvas, size, center, marked: marked, aimed: aimed),
      ),
    );
  }

  void _drawActivePad(
    Canvas canvas,
    Size size,
    _Vec3 center, {
    required bool marked,
    required bool aimed,
  }) {
    final double y = center.y - 0.45;
    final List<Offset?> pts = <Offset?>[
      projectPoint(_Vec3(center.x - 0.46, y, center.z - 0.46), cam, size),
      projectPoint(_Vec3(center.x + 0.46, y, center.z - 0.46), cam, size),
      projectPoint(_Vec3(center.x + 0.46, y, center.z + 0.46), cam, size),
      projectPoint(_Vec3(center.x - 0.46, y, center.z + 0.46), cam, size),
    ];
    if (pts.any((Offset? p) => p == null)) return;
    final Path path = Path()
      ..moveTo(pts[0]!.dx, pts[0]!.dy)
      ..lineTo(pts[1]!.dx, pts[1]!.dy)
      ..lineTo(pts[2]!.dx, pts[2]!.dy)
      ..lineTo(pts[3]!.dx, pts[3]!.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = aimed
            ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
            : Colors.white.withValues(alpha: 0.08),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = aimed
            ? const Color(0xFFFBBF24)
            : Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = aimed ? 1.8 : 1.0,
    );

    if (marked) {
      final Paint xPaint = Paint()
        ..color = const Color(0xFFF59E0B)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pts[0]!, pts[2]!, xPaint);
      canvas.drawLine(pts[1]!, pts[3]!, xPaint);
    }
  }

  void _addCharacterItems(List<_RenderItem> items, Canvas canvas, Size size) {
    final double swing = math.sin(walkPhase) * 0.25;
    _addVoxelItem(
      items,
      canvas,
      size,
      _Vec3(charX - 0.14, 0.35 + swing.abs() * 0.1, charZ),
      0.24,
      0.7,
      0.24,
      const Color(0xFF1D4ED8),
      const Color(0xFF2563EB),
      const Color(0xFF1E3A8A),
    );
    _addVoxelItem(
      items,
      canvas,
      size,
      _Vec3(charX + 0.14, 0.35 + swing.abs() * 0.1, charZ),
      0.24,
      0.7,
      0.24,
      const Color(0xFF1D4ED8),
      const Color(0xFF2563EB),
      const Color(0xFF1E3A8A),
    );
    _addVoxelItem(
      items,
      canvas,
      size,
      _Vec3(charX, 1.05, charZ),
      0.52,
      0.7,
      0.28,
      const Color(0xFF06B6D4),
      const Color(0xFF22D3EE),
      const Color(0xFF0E7490),
    );
    _addVoxelItem(
      items,
      canvas,
      size,
      _Vec3(charX, 1.65, charZ),
      0.48,
      0.48,
      0.48,
      const Color(0xFFFDBA74),
      const Color(0xFF78350F),
      const Color(0xFFFB923C),
    );
  }

  void _addExplosionItems(
    List<_RenderItem> items,
    Canvas canvas,
    Size size,
    VoxelExplosionState exp,
  ) {
    final _Vec3 base = cellWorldCenter(exp.layer, exp.row, exp.col);
    for (final DebrisParticle p in exp.particles) {
      final double t = exp.progress;
      final _Vec3 pos = _Vec3(
        base.x + p.vx * t,
        base.y + p.vy * t - 4.5 * t * t,
        base.z + p.vz * t,
      );
      if (pos.y < 0.05) continue;
      _addVoxelItem(
        items,
        canvas,
        size,
        pos,
        p.size,
        p.size,
        p.size,
        p.color,
        p.color,
        p.color,
      );
    }
  }

  void _paintActiveLayerClues(Canvas canvas, Size size) {
    final int gridSize = puzzle.size;
    final List<List<OreClue>> rowClues = puzzle.rowCluesForLayer(activeLayer);
    final List<List<OreClue>> colClues = puzzle.colCluesForLayer(activeLayer);

    final double rowSide = cam.right.x >= 0 ? -1.0 : 1.0;
    for (int r = 0; r < gridSize; r++) {
      final _Vec3 anchor = cellWorldCenter(
        activeLayer,
        r,
        rowSide < 0 ? 0 : gridSize - 1,
      );
      final Offset? p = projectPoint(
        _Vec3(anchor.x + rowSide * 1.15, anchor.y + 0.15, anchor.z),
        cam,
        size,
      );
      if (p == null) continue;
      final bool done = puzzle.isRowSatisfied(
        activeLayer,
        r,
        placedLayers[activeLayer][r],
      );
      _drawCluePill(canvas, size, p, rowClues[r], done);
    }

    final double colSide = cam.forward.z <= 0 ? 1.0 : -1.0;
    for (int c = 0; c < gridSize; c++) {
      final _Vec3 anchor = cellWorldCenter(
        activeLayer,
        colSide > 0 ? gridSize - 1 : 0,
        c,
      );
      final Offset? p = projectPoint(
        _Vec3(anchor.x, anchor.y + 0.15, anchor.z + colSide * 1.15),
        cam,
        size,
      );
      if (p == null) continue;
      final bool done = puzzle.isColSatisfied(
        activeLayer,
        c,
        placedLayers[activeLayer],
      );
      _drawCluePill(canvas, size, p, colClues[c], done);
    }
  }

  void _drawCluePill(
    Canvas canvas,
    Size size,
    Offset center,
    List<OreClue> clues,
    bool satisfied,
  ) {
    final double x = center.dx.clamp(28.0, size.width - 28.0);
    final double y = center.dy.clamp(112.0, size.height - 80.0);
    final String label = clues
        .map((OreClue c) => c.count == 0 ? '0' : '${c.count}')
        .join(' ');
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: satisfied ? const Color(0xFF4ADE80) : Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final Rect bg = Rect.fromCenter(
      center: Offset(x, y),
      width: tp.width + 12,
      height: 20,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bg, const Radius.circular(6)),
      Paint()
        ..color = satisfied
            ? const Color(0xFF064E3B).withValues(alpha: 0.85)
            : const Color(0xFF0F172A).withValues(alpha: 0.82),
    );
    tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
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

  _Vec3 normalized() {
    final double len = math.sqrt(x * x + y * y + z * z);
    if (len < 1e-8) return const _Vec3(0, 0, -1);
    return _Vec3(x / len, y / len, z / len);
  }
}

class _CameraBasis {
  const _CameraBasis({
    required this.pos,
    required this.forward,
    required this.right,
    required this.up,
  });

  final _Vec3 pos;
  final _Vec3 forward;
  final _Vec3 right;
  final _Vec3 up;
}

class _ProjectedPoint {
  const _ProjectedPoint(this.offset, this.depth);
  final Offset offset;
  final double depth;
}

class _RenderItem {
  const _RenderItem({required this.depth, required this.draw});
  final double depth;
  final VoidCallback draw;
}
