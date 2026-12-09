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
        vz: math.sin(angle) * speed,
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
  static const double _pedestalTop = 0.45;

  late final AnimationController _loopController;
  DateTime _lastTick = DateTime.now();

  double _charX = 0.0;
  double _charZ = 6.2;
  double _charYaw = 0.0;
  double _fpYaw = 0.0;
  double _walkForward = 0.0;
  double _walkStrafe = 0.0;
  double _walkPhase = 0.0;
  bool _isDragging = false;

  double _pitch = -0.38;
  double _zoom = 1.0;
  double _smoothLayerY = _pedestalTop + 0.55;

  int? _aimRow;
  int? _aimCol;

  int _lastSeenAnimTick = -1;
  double _placePop = 1.0;

  Size _lastSize = const Size(400, 600);

  @override
  void initState() {
    super.initState();
    _smoothLayerY = _pedestalTop + widget.activeLayer + 0.55;
    _charYaw = math.atan2(-_charX, _charZ);
    _fpYaw = _charYaw;
    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(_onFrame);
    _loopController.repeat();
  }

  @override
  void didUpdateWidget(covariant VoxelCanvas3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.firstPersonMode && !oldWidget.firstPersonMode) {
      _fpYaw = math.atan2(-_charX, _charZ);
      _pitch = -0.18;
    } else if (!widget.firstPersonMode && oldWidget.firstPersonMode) {
      _pitch = -0.38;
    }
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
      if (widget.firstPersonMode) {
        _fpYaw += deltaRadians;
      } else {
        _orbitCharacterAroundCenter(deltaRadians);
      }
    });
  }

  void resetCamera() {
    setState(() {
      _charX = 0.0;
      _charZ = 6.2;
      _charYaw = math.atan2(-_charX, _charZ);
      _fpYaw = _charYaw;
      _pitch = widget.firstPersonMode ? -0.18 : -0.38;
      _zoom = 1.0;
      _walkPhase = 0.0;
    });
  }

  double _activePadY(int layer) => _pedestalTop + layer + 0.06;

  Offset? getActiveCellScreenCenter(int row, int col, {Size? overrideSize}) {
    final Size sz = overrideSize ?? _lastSize;
    if (sz.width <= 0 || sz.height <= 0) return null;
    final _CameraBasis cam = _computeCamera();
    final _Vec3 center = _cellWorldCenter(widget.activeLayer, row, col);
    final double padY = _activePadY(widget.activeLayer);
    return _projectPoint(_Vec3(center.x, padY, center.z), cam, sz);
  }

  void _orbitCharacterAroundCenter(double angleRadians) {
    final double cosT = math.cos(angleRadians);
    final double sinT = math.sin(angleRadians);
    final double nx = _charX * cosT - _charZ * sinT;
    final double nz = _charX * sinT + _charZ * cosT;
    _charX = nx;
    _charZ = nz;
    _charYaw = math.atan2(-_charX, _charZ);
    _fpYaw = _charYaw;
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

    final double targetLayerY = _pedestalTop + widget.activeLayer + 0.55;
    _smoothLayerY +=
        (targetLayerY - _smoothLayerY) * (dt * 7.5).clamp(0.0, 1.0);

    if (_walkForward.abs() > 0.02 || _walkStrafe.abs() > 0.02) {
      const double speed = 4.2;
      final double rNow = math.sqrt(_charX * _charX + _charZ * _charZ);
      final double radX = rNow > 0.001 ? _charX / rNow : 0.0;
      final double radZ = rNow > 0.001 ? _charZ / rNow : 1.0;

      final double fwdX;
      final double fwdZ;
      final double rightX;
      final double rightZ;
      if (widget.firstPersonMode) {
        fwdX = math.sin(_fpYaw);
        fwdZ = -math.cos(_fpYaw);
        rightX = math.cos(_fpYaw);
        rightZ = math.sin(_fpYaw);
      } else {
        fwdX = -radX;
        fwdZ = -radZ;
        rightX = radZ;
        rightZ = -radX;
      }

      final double vx = fwdX * _walkForward + rightX * _walkStrafe;
      final double vz = fwdZ * _walkForward + rightZ * _walkStrafe;
      final double len = math.sqrt(vx * vx + vz * vz);
      if (len > 0.001) {
        final double nx = vx / len;
        final double nz = vz / len;
        _charX += nx * speed * dt;
        _charZ += nz * speed * dt;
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

      _charYaw = math.atan2(-_charX, _charZ);
      if (!widget.firstPersonMode) {
        _fpYaw = _charYaw;
      }
    } else if (!_isDragging) {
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
    final double y = _pedestalTop + layer + 0.5;
    return _Vec3(x, y, z);
  }

  _CameraBasis _computeCamera() {
    if (widget.firstPersonMode) {
      final double bob = math.sin(_walkPhase * 2.0).abs() * 0.06;
      final _Vec3 camPos = _Vec3(_charX, 1.65 + bob, _charZ);
      final double cp = math.cos(_pitch);
      final _Vec3 forward = _Vec3(
        math.sin(_fpYaw) * cp,
        math.sin(_pitch),
        -math.cos(_fpYaw) * cp,
      ).normalized();
      final _Vec3 right = forward.cross(const _Vec3(0, 1, 0)).normalized();
      final _Vec3 up = right.cross(forward).normalized();
      return _CameraBasis(pos: camPos, forward: forward, right: right, up: up);
    } else {
      final double r = math.sqrt(_charX * _charX + _charZ * _charZ);
      final double radX = r > 0.001 ? _charX / r : 0.0;
      final double radZ = r > 0.001 ? _charZ / r : 1.0;
      const double backDist = 3.2;
      final double camX = _charX + radX * backDist;
      final double camZ = _charZ + radZ * backDist;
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
    final double dist2 = rel.x * rel.x + rel.y * rel.y + rel.z * rel.z;
    return _ProjectedPoint(Offset(sx, sy), dist2);
  }

  void _handleTapUp(TapUpDetails details) {
    final Offset tap = details.localPosition;
    final _CameraBasis cam = _computeCamera();
    final int size = widget.puzzle.size;
    final int layer = widget.activeLayer;
    final double padY = _activePadY(layer);

    int? hitRow;
    int? hitCol;
    double bestDist2 = double.infinity;

    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        final _Vec3 center = _cellWorldCenter(layer, r, c);
        final List<Offset?> corners = <Offset?>[
          _projectPoint(
            _Vec3(center.x - 0.5, padY, center.z - 0.5),
            cam,
            _lastSize,
          ),
          _projectPoint(
            _Vec3(center.x + 0.5, padY, center.z - 0.5),
            cam,
            _lastSize,
          ),
          _projectPoint(
            _Vec3(center.x + 0.5, padY, center.z + 0.5),
            cam,
            _lastSize,
          ),
          _projectPoint(
            _Vec3(center.x - 0.5, padY, center.z + 0.5),
            cam,
            _lastSize,
          ),
        ];
        if (corners.any((Offset? p) => p == null)) continue;
        final List<Offset> poly = corners.cast<Offset>();
        if (_pointInQuad(tap, poly)) {
          final Offset? c2d = _projectPoint(
            _Vec3(center.x, padY, center.z),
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
          final Offset? p = _projectPoint(
            _Vec3(center.x, padY, center.z),
            cam,
            _lastSize,
          );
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
          onScaleStart: (_) {
            _isDragging = true;
          },
          onScaleUpdate: (ScaleUpdateDetails details) {
            setState(() {
              if (widget.firstPersonMode) {
                _fpYaw += details.focalPointDelta.dx * 0.008;
                _pitch = (_pitch - details.focalPointDelta.dy * 0.006).clamp(
                  -0.85,
                  0.55,
                );
              } else {
                final double dx = details.focalPointDelta.dx;
                if (dx.abs() > 0.01) {
                  _orbitCharacterAroundCenter(-dx * 0.008);
                  _walkPhase += dx.abs() * 0.05;
                }
                _pitch = (_pitch - details.focalPointDelta.dy * 0.006).clamp(
                  -0.80,
                  -0.10,
                );
              }
              if (details.scale != 1.0) {
                _zoom = (_zoom * (1.0 + (details.scale - 1.0) * 0.08)).clamp(
                  0.75,
                  1.55,
                );
              }
            });
          },
          onScaleEnd: (_) {
            _isDragging = false;
          },
          onTapUp: _handleTapUp,
          child: CustomPaint(
            size: _lastSize,
            painter: _VoxelWorldPainter(
              puzzle: widget.puzzle,
              activeLayer: widget.activeLayer,
              placedLayers: widget.placedLayers,
              markedLayers: widget.markedLayers,
              selectedOre: widget.selectedOre,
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
              pedestalTop: _pedestalTop,
              activePadY: _activePadY(widget.activeLayer),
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
    required this.selectedOre,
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
    required this.pedestalTop,
    required this.activePadY,
    required this.cam,
    required this.projectPoint,
    required this.projectPointWithDepth,
    required this.cellWorldCenter,
  });

  final NonogramPuzzle puzzle;
  final int activeLayer;
  final List<List<List<OreType?>>> placedLayers;
  final List<List<List<bool>>> markedLayers;
  final OreType? selectedOre;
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
  final double pedestalTop;
  final double activePadY;
  final _CameraBasis cam;
  final Offset? Function(_Vec3, _CameraBasis, Size) projectPoint;
  final _ProjectedPoint? Function(_Vec3, _CameraBasis, Size)
  projectPointWithDepth;
  final _Vec3 Function(int, int, int) cellWorldCenter;

  @override
  void paint(Canvas canvas, Size size) {
    _paintSky(canvas, size);

    final bool hasBlast = explosion != null && explosion!.progress < 1.0;
    if (hasBlast) {
      final double t = explosion!.progress;
      final double shake = (1.0 - t) * 9.0;
      canvas.save();
      canvas.translate(
        math.sin(t * 52.0) * shake,
        math.cos(t * 44.0) * shake * 0.7,
      );
    }

    // 1) Draw courtyard floor tiles FIRST (clean underlayer, no block overlap)
    for (int gx = -8; gx <= 8; gx += 2) {
      for (int gz = -8; gz <= 8; gz += 2) {
        final bool isCobble = gx.abs() <= 3 && gz.abs() <= 3;
        final bool alt = ((gx + gz) ~/ 2) % 2 == 0;
        final Color c = isCobble
            ? (alt ? const Color(0xFF475569) : const Color(0xFF334155))
            : (alt ? const Color(0xFF15803D) : const Color(0xFF166534));
        _drawFloorTile(canvas, size, gx.toDouble(), gz.toDouble(), c);
      }
    }

    final List<_RenderItem> items = <_RenderItem>[];

    // 2) Central stone pedestal + dark slate base rim
    _addVoxelItem(
      items,
      canvas,
      size,
      const _Vec3(0.0, 0.07, 0.0),
      4.8,
      0.14,
      4.8,
      const Color(0xFF1E293B),
      const Color(0xFF334155),
      const Color(0xFF0F172A),
    );
    _addVoxelItem(
      items,
      canvas,
      size,
      _Vec3(0.0, pedestalTop * 0.5, 0.0),
      4.4,
      pedestalTop,
      4.4,
      const Color(0xFF475569),
      const Color(0xFF64748B),
      const Color(0xFF334155),
    );

    // 3) 4 corner stone pillars with glowing amber lanterns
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

    // 4) 4 voxel trees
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

    // 5) 360° perimeter low stone wall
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

    // 6) Bottom-up 3D sculpture (layers 0..activeLayer)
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
              bottomColor: placed.darkColor,
              veinColor: placed.veinColor,
              highlight: isActive,
            );
          } else if (isActive) {
            final bool isAimed = aimRow == r && aimCol == c;
            _addActivePadItem(
              items,
              canvas,
              size,
              _Vec3(center.x, activePadY, center.z),
              marked: marked,
              aimed: isAimed,
            );
          }
        }
      }
    }

    // 7) 7-part yaw-rotated Minecraft builder character (3rd-person only)
    if (!firstPersonMode) {
      _addCharacterItems(items, canvas, size);
    }

    // 8) 3D TNT explosion (pulsing TNT cube, shockwave, 40 debris cubes)
    if (explosion != null) {
      _addExplosionItems(items, canvas, size, explosion!);
    }

    items.sort((_RenderItem a, _RenderItem b) => b.depth.compareTo(a.depth));
    for (final _RenderItem item in items) {
      item.draw();
    }

    // 9) 3D floating color-coded row/col clues anchored to activeLayer
    _paintActiveLayerClues(canvas, size);

    // 10) 1st-person crosshair & held 3D ore cube
    if (firstPersonMode) {
      _paintFirstPersonHud(canvas, size);
    }

    if (hasBlast) {
      canvas.restore();
      final double t = explosion!.progress;
      final double flashAlpha = ((1.0 - t) * 0.34).clamp(0.0, 0.34);
      if (flashAlpha > 0.01) {
        final Paint flash = Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              Colors.transparent,
              const Color(0xFFEF4444).withValues(alpha: flashAlpha),
            ],
            stops: const <double>[0.45, 1.0],
          ).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, flash);
      }
    }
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

    final Paint cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22);
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.12, size.height * 0.10, 66, 16),
      cloudPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.45, size.height * 0.07, 52, 14),
      cloudPaint,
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
    Color? bottomColor,
    Color? veinColor,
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
          bottomColor: bottomColor,
          veinColor: veinColor,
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
    Color? bottomColor,
    Color? veinColor,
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

    void drawFace(List<int> idx, Color c, {bool drawFlecks = false}) {
      if (idx.any((int i) => p[i] == null)) return;
      final Offset p0 = p[idx[0]]!;
      final Offset p1 = p[idx[1]]!;
      final Offset p2 = p[idx[2]]!;
      final Offset p3 = p[idx[3]]!;
      final Path path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = c);

      if (drawFlecks && veinColor != null) {
        final Paint fleckPaint = Paint()..color = veinColor;
        _drawQuadPatch(
          canvas,
          p0,
          p1,
          p2,
          p3,
          0.20,
          0.22,
          0.18,
          0.18,
          fleckPaint,
        );
        _drawQuadPatch(
          canvas,
          p0,
          p1,
          p2,
          p3,
          0.58,
          0.56,
          0.20,
          0.16,
          fleckPaint,
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = highlight
              ? Colors.white.withValues(alpha: 0.38)
              : Colors.black.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = highlight ? 1.2 : 0.8,
      );
    }

    if (cam.pos.z < center.z - hz) {
      drawFace(<int>[0, 1, 2, 3], frontColor, drawFlecks: true);
    } else if (cam.pos.z > center.z + hz) {
      drawFace(<int>[4, 5, 6, 7], frontColor, drawFlecks: true);
    }
    if (cam.pos.x < center.x - hx) {
      drawFace(<int>[0, 3, 7, 4], sideColor, drawFlecks: true);
    } else if (cam.pos.x > center.x + hx) {
      drawFace(<int>[1, 2, 6, 5], sideColor, drawFlecks: true);
    }
    if (cam.pos.y > center.y + hy) {
      drawFace(<int>[3, 2, 6, 7], topColor, drawFlecks: true);
    } else if (cam.pos.y < center.y - hy) {
      drawFace(<int>[0, 1, 5, 4], bottomColor ?? sideColor);
    }
  }

  void _drawQuadPatch(
    Canvas canvas,
    Offset p0,
    Offset p1,
    Offset p2,
    Offset p3,
    double u,
    double v,
    double du,
    double dv,
    Paint paint,
  ) {
    Offset lerpQuad(double s, double t) {
      final Offset top = Offset.lerp(p0, p1, s)!;
      final Offset bot = Offset.lerp(p3, p2, s)!;
      return Offset.lerp(top, bot, t)!;
    }

    final Offset a = lerpQuad(u, v);
    final Offset b = lerpQuad(u + du, v);
    final Offset c = lerpQuad(u + du, v + dv);
    final Offset d = lerpQuad(u, v + dv);
    final Path patch = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..close();
    canvas.drawPath(patch, paint);
  }

  void _addRotatedVoxelItem(
    List<_RenderItem> items,
    Canvas canvas,
    Size size,
    _Vec3 center,
    double yaw,
    double sx,
    double sy,
    double sz,
    Color frontColor,
    Color topColor,
    Color sideColor,
  ) {
    final _ProjectedPoint? proj = projectPointWithDepth(center, cam, size);
    if (proj == null) return;
    items.add(
      _RenderItem(
        depth: proj.depth,
        draw: () {
          final _Vec3 right = _Vec3(math.cos(yaw), 0, math.sin(yaw));
          const _Vec3 up = _Vec3(0, 1, 0);
          final _Vec3 fwd = _Vec3(math.sin(yaw), 0, -math.cos(yaw));
          final double hx = sx * 0.5;
          final double hy = sy * 0.5;
          final double hz = sz * 0.5;

          final List<_Vec3> v = <_Vec3>[
            center - right * hx - up * hy - fwd * hz,
            center + right * hx - up * hy - fwd * hz,
            center + right * hx + up * hy - fwd * hz,
            center - right * hx + up * hy - fwd * hz,
            center - right * hx - up * hy + fwd * hz,
            center + right * hx - up * hy + fwd * hz,
            center + right * hx + up * hy + fwd * hz,
            center - right * hx + up * hy + fwd * hz,
          ];
          final List<Offset?> p = v
              .map((_Vec3 pt) => projectPoint(pt, cam, size))
              .toList();

          void drawFace(List<int> idx, _Vec3 normal, double ext, Color c) {
            final _Vec3 faceCenter = center + normal * ext;
            if ((cam.pos - faceCenter).dot(normal) <= 0) return;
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
                ..color = Colors.black.withValues(alpha: 0.25)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 0.8,
            );
          }

          drawFace(<int>[0, 1, 2, 3], fwd * -1, hz, frontColor);
          drawFace(<int>[4, 5, 6, 7], fwd, hz, frontColor);
          drawFace(<int>[0, 3, 7, 4], right * -1, hx, sideColor);
          drawFace(<int>[1, 2, 6, 5], right, hx, sideColor);
          drawFace(<int>[3, 2, 6, 7], up, hy, topColor);
        },
      ),
    );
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
    final double y = center.y;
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
            : Colors.white.withValues(alpha: 0.34)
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
    final double swing = math.sin(walkPhase) * 0.26;
    final _Vec3 right = _Vec3(math.cos(charYaw), 0, math.sin(charYaw));
    final _Vec3 fwd = _Vec3(math.sin(charYaw), 0, -math.cos(charYaw));
    final _Vec3 base = _Vec3(charX, 0.0, charZ);

    _Vec3 localPos(double lx, double ly, double lz) =>
        base + right * lx + _Vec3(0, ly, 0) + fwd * lz;

    // 1) Left leg
    _addRotatedVoxelItem(
      items,
      canvas,
      size,
      localPos(-0.13, 0.35 + swing.abs() * 0.08, swing),
      charYaw,
      0.22,
      0.70,
      0.22,
      const Color(0xFF1D4ED8),
      const Color(0xFF2563EB),
      const Color(0xFF1E3A8A),
    );
    // 2) Right leg
    _addRotatedVoxelItem(
      items,
      canvas,
      size,
      localPos(0.13, 0.35 + swing.abs() * 0.08, -swing),
      charYaw,
      0.22,
      0.70,
      0.22,
      const Color(0xFF1D4ED8),
      const Color(0xFF2563EB),
      const Color(0xFF1E3A8A),
    );
    // 3) Torso
    _addRotatedVoxelItem(
      items,
      canvas,
      size,
      localPos(0.0, 1.04, 0.0),
      charYaw,
      0.48,
      0.68,
      0.26,
      const Color(0xFF06B6D4),
      const Color(0xFF22D3EE),
      const Color(0xFF0E7490),
    );
    // 4) Left arm
    _addRotatedVoxelItem(
      items,
      canvas,
      size,
      localPos(-0.34, 1.04, -swing * 0.9),
      charYaw,
      0.18,
      0.64,
      0.18,
      const Color(0xFFFDBA74),
      const Color(0xFF06B6D4),
      const Color(0xFFFB923C),
    );
    // 5) Right arm (extended forward holding block)
    _addRotatedVoxelItem(
      items,
      canvas,
      size,
      localPos(0.34, 1.04, 0.14 + swing * 0.6),
      charYaw,
      0.18,
      0.64,
      0.22,
      const Color(0xFFFDBA74),
      const Color(0xFF06B6D4),
      const Color(0xFFFB923C),
    );
    // 6) Head
    _addRotatedVoxelItem(
      items,
      canvas,
      size,
      localPos(0.0, 1.63, 0.0),
      charYaw,
      0.46,
      0.46,
      0.46,
      const Color(0xFFFDBA74),
      const Color(0xFF78350F),
      const Color(0xFFFB923C),
    );
    // 7) Held miniature selected ore block
    _addRotatedVoxelItem(
      items,
      canvas,
      size,
      localPos(0.38, 0.96, 0.34 + swing * 0.6),
      charYaw,
      0.24,
      0.24,
      0.24,
      selectedOre?.baseColor ?? const Color(0xFF475569),
      selectedOre?.topColor ?? const Color(0xFF94A3B8),
      selectedOre?.sideColor ?? const Color(0xFF334155),
    );
  }

  void _addExplosionItems(
    List<_RenderItem> items,
    Canvas canvas,
    Size size,
    VoxelExplosionState exp,
  ) {
    final _Vec3 base = cellWorldCenter(exp.layer, exp.row, exp.col);
    final double t = exp.progress;

    // Pulsing TNT block + fiery core before full scatter
    if (t < 0.24) {
      final bool whiteFlash = ((t * 32).floor() % 2) == 1;
      final double pulse = 0.95 + 0.22 * math.sin(t * 50.0);
      final Color body = whiteFlash ? Colors.white : const Color(0xFFDC2626);
      final Color top = whiteFlash ? Colors.white : const Color(0xFFEF4444);
      final Color side = whiteFlash
          ? const Color(0xFFFEE2E2)
          : const Color(0xFF991B1B);
      _addVoxelItem(
        items,
        canvas,
        size,
        base,
        pulse,
        pulse,
        pulse,
        body,
        top,
        side,
        veinColor: Colors.white,
        highlight: true,
      );
    }

    // Shockwave ring on active layer
    if (t >= 0.08 && t < 0.95) {
      final _ProjectedPoint? proj = projectPointWithDepth(base, cam, size);
      if (proj != null) {
        items.add(
          _RenderItem(
            depth: proj.depth - 0.1,
            draw: () {
              final Offset? c = projectPoint(base, cam, size);
              if (c == null) return;
              final double radius = 22.0 + t * 95.0;
              final double alpha = ((1.0 - t) * 0.8).clamp(0.0, 0.8);
              canvas.drawCircle(
                c,
                radius,
                Paint()
                  ..color = const Color(0xFFF97316).withValues(alpha: alpha)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = (1.0 - t) * 8.0 + 1.5,
              );
            },
          ),
        );
      }
    }

    for (final DebrisParticle p in exp.particles) {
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
    final double half = (gridSize - 1) / 2.0;
    final List<List<OreClue>> rowClues = puzzle.rowCluesForLayer(activeLayer);
    final List<List<OreClue>> colClues = puzzle.colCluesForLayer(activeLayer);

    final double rowSide = cam.right.x >= 0 ? -1.0 : 1.0;
    for (int r = 0; r < gridSize; r++) {
      final double edgeX = rowSide < 0 ? -half - 1.05 : half + 1.05;
      final Offset? p = projectPoint(
        _Vec3(edgeX, activePadY + 0.18, r - half),
        cam,
        size,
      );
      if (p == null) continue;
      final bool done = puzzle.isRowSatisfied(
        activeLayer,
        r,
        placedLayers[activeLayer][r],
      );
      _drawClueChips(canvas, size, p, rowClues[r], done);
    }

    final double colSide = cam.forward.z <= 0 ? -1.0 : 1.0;
    for (int c = 0; c < gridSize; c++) {
      final double edgeZ = colSide < 0 ? -half - 1.05 : half + 1.05;
      final Offset? p = projectPoint(
        _Vec3(c - half, activePadY + 0.18, edgeZ),
        cam,
        size,
      );
      if (p == null) continue;
      final bool done = puzzle.isColSatisfied(
        activeLayer,
        c,
        placedLayers[activeLayer],
      );
      _drawClueChips(canvas, size, p, colClues[c], done);
    }
  }

  void _drawClueChips(
    Canvas canvas,
    Size size,
    Offset center,
    List<OreClue> clues,
    bool satisfied,
  ) {
    final List<TextPainter> painters = <TextPainter>[];
    final List<double> chipWidths = <double>[];
    double totalWidth = 0;
    for (int i = 0; i < clues.length; i++) {
      final OreClue clue = clues[i];
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: clue.count == 0 ? '0' : '${clue.count}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            shadows: <Shadow>[Shadow(color: Colors.black87, blurRadius: 2.0)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painters.add(tp);
      final double w = math.max(15.0, tp.width + 7.0);
      chipWidths.add(w);
      totalWidth += w + (i > 0 ? 3.0 : 0.0);
    }

    final double pillWidth = totalWidth + 8.0;
    const double pillHeight = 20.0;
    final double halfW = pillWidth * 0.5;
    final double x = center.dx.clamp(
      halfW + 6.0,
      math.max(halfW + 6.0, size.width - halfW - 6.0),
    );
    final double y = center.dy.clamp(16.0, math.max(16.0, size.height - 20.0));

    final Rect bg = Rect.fromCenter(
      center: Offset(x, y),
      width: pillWidth,
      height: pillHeight,
    );
    final RRect bgRRect = RRect.fromRectAndRadius(bg, const Radius.circular(6));
    canvas.drawRRect(
      bgRRect,
      Paint()
        ..color = satisfied
            ? const Color(0xFF064E3B).withValues(alpha: 0.90)
            : const Color(0xFF0F172A).withValues(alpha: 0.86),
    );
    canvas.drawRRect(
      bgRRect,
      Paint()
        ..color = satisfied
            ? const Color(0xFF4ADE80)
            : Colors.white.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = satisfied ? 1.4 : 0.9,
    );

    double curX = bg.left + 4.0;
    for (int i = 0; i < clues.length; i++) {
      final OreClue clue = clues[i];
      final double w = chipWidths[i];
      final Rect chipRect = Rect.fromLTWH(
        curX,
        bg.top + 2.5,
        w,
        pillHeight - 5.0,
      );
      final RRect chipRRect = RRect.fromRectAndRadius(
        chipRect,
        const Radius.circular(4),
      );
      canvas.drawRRect(
        chipRRect,
        Paint()..color = clue.ore?.baseColor ?? const Color(0xFF334155),
      );
      canvas.drawRRect(
        chipRRect,
        Paint()
          ..color = clue.ore?.topColor ?? const Color(0xFF64748B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      final TextPainter tp = painters[i];
      tp.paint(
        canvas,
        Offset(
          chipRect.left + (w - tp.width) * 0.5,
          chipRect.top + (chipRect.height - tp.height) * 0.5,
        ),
      );
      curX += w + 3.0;
    }
  }

  void _paintFirstPersonHud(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.48);
    final Paint crossPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - 8, center.dy),
      Offset(center.dx + 8, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 8),
      Offset(center.dx, center.dy + 8),
      crossPaint,
    );

    // Bottom-right bobbing 3D held block
    final double bob = math.sin(walkPhase * 2.0) * 5.0;
    final Offset blockCenter = Offset(size.width - 52, size.height - 54 + bob);
    const double r = 24.0;
    final Color topCol = selectedOre?.topColor ?? const Color(0xFF94A3B8);
    final Color frontCol = selectedOre?.baseColor ?? const Color(0xFF475569);
    final Color sideCol = selectedOre?.sideColor ?? const Color(0xFF334155);

    final Path top = Path()
      ..moveTo(blockCenter.dx, blockCenter.dy - r)
      ..lineTo(blockCenter.dx + r, blockCenter.dy - r * 0.45)
      ..lineTo(blockCenter.dx, blockCenter.dy + r * 0.1)
      ..lineTo(blockCenter.dx - r, blockCenter.dy - r * 0.45)
      ..close();
    final Path left = Path()
      ..moveTo(blockCenter.dx - r, blockCenter.dy - r * 0.45)
      ..lineTo(blockCenter.dx, blockCenter.dy + r * 0.1)
      ..lineTo(blockCenter.dx, blockCenter.dy + r * 1.1)
      ..lineTo(blockCenter.dx - r, blockCenter.dy + r * 0.55)
      ..close();
    final Path right = Path()
      ..moveTo(blockCenter.dx, blockCenter.dy + r * 0.1)
      ..lineTo(blockCenter.dx + r, blockCenter.dy - r * 0.45)
      ..lineTo(blockCenter.dx + r, blockCenter.dy + r * 0.55)
      ..lineTo(blockCenter.dx, blockCenter.dy + r * 1.1)
      ..close();

    canvas.drawPath(top, Paint()..color = topCol);
    canvas.drawPath(left, Paint()..color = frontCol);
    canvas.drawPath(right, Paint()..color = sideCol);
    final Paint stroke = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(top, stroke);
    canvas.drawPath(left, stroke);
    canvas.drawPath(right, stroke);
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
