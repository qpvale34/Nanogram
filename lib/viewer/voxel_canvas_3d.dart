// ignore_for_file: library_private_types_in_public_api

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/nonogram_puzzle.dart';
import 'glb_3d_viewer.dart';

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

// The shared Stage 1 Sculta molds use 0.20-unit blocks on a 0.22-unit pitch.
extension TrophyGrid on GlbMeshData {
  int stageCellForTriangle(GlbTriangle triangle) {
    final material = materials[triangle.materialIndex].name;
    if (material == 'slate_matte' || material == 'gold_trim') {
      return -1;
    }
    double rawCenter(int axis) {
      final sum =
          vertices[triangle.i0 * 3 + axis] +
          vertices[triangle.i1 * 3 + axis] +
          vertices[triangle.i2 * 3 + axis];
      return sum * normRadius / 3 + normCenter[axis];
    }

    final col = (rawCenter(0) / 0.22).round() + 2;
    final row = ((rawCenter(1) - 0.65) / 0.22).round();
    return row * 5 + col;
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
  static const double _heroYaw = 0.18;
  static const double _heroPitch = 0.25;
  static const double _heroZoom = 1.0;

  double _yaw = _heroYaw;
  double _pitch = _heroPitch;
  double _zoom = _heroZoom;
  double _baseZoom = _heroZoom;

  double _confirmPop = 1.0;

  Size _viewportSize = Size.zero;

  GlbMeshData? _glbMesh;
  List<int>? _glbTriCells;
  Float64List? _glbWorldVerts;
  String? _loadedAssetPath;

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();

    _ticker = createTicker(_onTick);
    _loadGlbMesh();
  }

  @override
  void didUpdateWidget(covariant VoxelCanvas3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.confirmAnimTick != oldWidget.confirmAnimTick) {
      _confirmPop = 0.0;
      _lastTick = Duration.zero;
      if (!_ticker.isActive) _ticker.start();
    }
    if (widget.puzzle.glbAssetPath != _loadedAssetPath) {
      _loadGlbMesh();
    }
  }

  Future<void> _loadGlbMesh() async {
    final String assetPath = widget.puzzle.glbAssetPath;
    _loadedAssetPath = assetPath;
    _glbMesh = null;
    _glbTriCells = null;
    _glbWorldVerts = null;
    try {
      final GlbMeshData mesh = await GlbLoader.fromAsset(assetPath);
      if (!mounted || _loadedAssetPath != assetPath) return;
      final double cx = mesh.normCenter[0];
      final double cy = mesh.normCenter[1];
      final double cz = mesh.normCenter[2];
      final double r = mesh.normRadius;
      final List<double> verts = mesh.vertices;
      final Float64List worldVerts = Float64List(verts.length);
      for (int i = 0; i < verts.length; i += 3) {
        final double rawX = verts[i] * r + cx;
        final double rawY = verts[i + 1] * r + cy;
        final double rawZ = verts[i + 2] * r + cz;
        worldVerts[i] = rawX / 0.22;
        worldVerts[i + 1] = _pedestalTop + (rawY - 0.54) / 0.22;
        worldVerts[i + 2] = rawZ / 0.22;
      }
      final triCells = mesh.triangles.map(mesh.stageCellForTriangle).toList();
      setState(() {
        _glbMesh = mesh;
        _glbTriCells = triCells;
        _glbWorldVerts = worldVerts;
      });
    } catch (_) {
      // Fallback to procedural voxels if GLB fails to load.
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
    if (_confirmPop < 1.0) {
      _confirmPop = (_confirmPop + dt * 2.2).clamp(0.0, 1.0);
      dirty = true;
    }

    if (_confirmPop >= 1.0) _ticker.stop();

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
    const double r = 19.0;
    const double focusY = 1.7;
    final double cosP = math.cos(_pitch);
    final double sinP = math.sin(_pitch);
    final double sinY = math.sin(_yaw);
    final double cosY = math.cos(_yaw);

    final _Vec3 target = _Vec3(0, focusY, 0);
    final _Vec3 camPos = _Vec3(
      r * cosP * sinY,
      focusY + r * sinP,
      r * cosP * cosY,
    );

    final _Vec3 forward = (target - camPos).normalized();
    final _Vec3 worldUp = const _Vec3(0, 1, 0);
    final _Vec3 right = forward.cross(worldUp).normalized();
    final _Vec3 up = right.cross(forward).normalized();

    // Frame all five rows while editing. Pull back to include the whole plinth on confirmation.
    final double width = math.max(1.0, size.width);
    final double height = math.max(
      1.0,
      size.height - (widget.workbenchOpen ? 8 : 50),
    );
    double focal = double.infinity;
    for (final double y in [
      -2.02,
      -0.42,
      _pedestalTop,
      _pedestalTop + widget.puzzle.height,
    ]) {
      final bool base = y < _pedestalTop;
      final double halfWidth = base ? 4.1 : 2.5;
      final double halfDepth = base ? 4.1 : 0.5;
      for (final double x in [-halfWidth, halfWidth]) {
        for (final double z in [-halfDepth, halfDepth]) {
          final delta = _Vec3(x, y, z) - camPos;
          final depth = delta.dot(forward);
          if (!base || !widget.workbenchOpen) {
            focal = math.min(
              focal,
              width * 0.46 * depth / delta.dot(right).abs(),
            );
          }
          focal = math.min(focal, height * 0.47 * depth / delta.dot(up).abs());
        }
      }
    }
    return _CameraBasis(
      camPos: camPos,
      forward: forward,
      right: right,
      up: up,
      focal: focal * _zoom,
      center: Offset(width * 0.5, height * 0.5),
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

        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onScaleStart: (ScaleStartDetails details) {
                _baseZoom = _zoom;
              },
              onScaleUpdate: (ScaleUpdateDetails details) {
                setState(() {
                  if (details.pointerCount >= 2 && details.scale != 1.0) {
                    _zoom = (_baseZoom * details.scale).clamp(0.72, 1.65);
                  } else {
                    _yaw += details.focalPointDelta.dx * 0.01;
                    _pitch = (_pitch + details.focalPointDelta.dy * 0.008)
                        .clamp(0.12, 1.18);
                  }
                });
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
                    glbMesh: _glbMesh,
                    glbTriCells: _glbTriCells,
                    glbWorldVerts: _glbWorldVerts,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: IconButton.filledTonal(
                tooltip: 'Platformu 45° döndür',
                onPressed: () => setState(() => _yaw += math.pi / 4),
                icon: const Icon(Icons.rotate_right),
              ),
            ),
          ],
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
    this.glbMesh,
    this.glbTriCells,
    this.glbWorldVerts,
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
  final GlbMeshData? glbMesh;
  final List<int>? glbTriCells;
  final Float64List? glbWorldVerts;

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
    final _ProjectedPoint? shadowCenter = camera.project(
      const _Vec3(0, -2.02, 0),
    );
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

    final int n = puzzle.size;
    final int d = puzzle.depth;
    final double halfSpan = (n - 1) / 2.0;
    final double halfDepthSpan = (d - 1) / 2.0;
    // 5. Collect depth-sorted atomic draw ops for GLB triangles, cubes, empty active pads, and debris
    final List<_DrawOp> ops = <_DrawOp>[];
    final bool hasGlb =
        glbMesh != null && glbTriCells != null && glbWorldVerts != null;

    if (hasGlb) {
      final GlbMeshData mesh = glbMesh!;
      final List<int> cells = glbTriCells!;
      final Float64List wv = glbWorldVerts!;
      void drawFace(
        GlbTriangle tri,
        GlbMaterial mat,
        double dx,
        double dropOffset,
        double alpha,
      ) {
        final int i0 = tri.i0 * 3;
        final int i1 = tri.i1 * 3;
        final int i2 = tri.i2 * 3;
        final _Vec3 v0 = _Vec3(
          wv[i0] + dx,
          wv[i0 + 1] + dropOffset,
          wv[i0 + 2],
        );
        final _Vec3 v1 = _Vec3(
          wv[i1] + dx,
          wv[i1 + 1] + dropOffset,
          wv[i1 + 2],
        );
        final _Vec3 v2 = _Vec3(
          wv[i2] + dx,
          wv[i2 + 1] + dropOffset,
          wv[i2 + 2],
        );
        final _ProjectedPoint? p0 = camera.project(v0);
        final _ProjectedPoint? p1 = camera.project(v1);
        final _ProjectedPoint? p2 = camera.project(v2);
        if (p0 == null || p1 == null || p2 == null) return;

        final _Vec3 edge1 = v1 - v0;
        final _Vec3 edge2 = v2 - v0;
        final _Vec3 normal = edge1.cross(edge2).normalized();
        final _Vec3 center = (v0 + v1 + v2) * (1.0 / 3.0);
        final _Vec3 toCam = (camera.camPos - center).normalized();
        if (normal.dot(toCam) <= 0.0) return;

        final Color shaded = mat
            .studioColor(
              normal.dot(camera.right),
              normal.dot(camera.up),
              -normal.dot(camera.forward),
            )
            .withValues(alpha: alpha);
        final Path path = Path()
          ..moveTo(p0.offset.dx, p0.offset.dy)
          ..lineTo(p1.offset.dx, p1.offset.dy)
          ..lineTo(p2.offset.dx, p2.offset.dy)
          ..close();

        ops.add(
          _DrawOp(
            paintOrder: mat.trophyPaintOrder(
              (camera.camPos.y - _pedestalTop) * 0.22 + 0.54,
            ),
            depth: (center - camera.camPos).dot(camera.forward),
            draw: (Canvas c2) {
              c2.drawPath(
                path,
                Paint()
                  ..isAntiAlias = false
                  ..color = shaded
                  ..style = PaintingStyle.fill,
              );
            },
          ),
        );
      }

      final templateCell = cells.firstWhere((cell) => cell >= 0);
      final blockFaces = <GlbTriangle>[];
      final oreMaterials = <OreType, GlbMaterial>{};
      for (int t = 0; t < mesh.triangles.length; t++) {
        final int cell = cells[t];
        double alpha = 1.0;
        double dropOffset = 0.0;
        if (cell >= 0) {
          final int y = cell ~/ 5;
          final int c = cell % 5;
          final face = mesh.triangles[t];
          if (cell == templateCell) blockFaces.add(face);
          final ore = puzzle.layers[y][0][c];
          if (ore == null) continue;
          oreMaterials[ore] = mesh.materials[face.materialIndex];
          if (!confirmedLayers[y]) continue;
          final bool ghosted = workbenchOpen && y > selectedLayer;
          alpha = ghosted ? 0.24 : 1.0;
          if (y == selectedLayer && confirmPop < 1.0) {
            final double eased = Curves.easeOutBack.transform(
              confirmPop.clamp(0.0, 1.0),
            );
            dropOffset = (1.0 - eased) * 0.65;
          }
        }
        final GlbTriangle tri = mesh.triangles[t];
        drawFace(tri, mesh.materials[tri.materialIndex], 0, dropOffset, alpha);
      }
      // Reuse one beveled block for provisional placements, including wrong guesses.
      for (int y = 0; y < puzzle.height; y++) {
        if (confirmedLayers[y]) continue;
        for (int c = 0; c < n; c++) {
          final ore = draftLayers[y][0][c];
          if (ore == null) continue;
          final material =
              oreMaterials[ore] ??
              GlbMaterial(
                baseColor: ore.baseColor,
                metallic: 0.18,
                roughness: 0.14,
              );
          for (final face in blockFaces) {
            drawFace(
              face,
              material,
              (c - templateCell % n).toDouble(),
              (y - templateCell ~/ n).toDouble(),
              0.9,
            );
          }
        }
      }
    }

    final building = confirmedLayers.contains(false);
    for (int y = 0; y < puzzle.height; y++) {
      final bool isConfirmed = confirmedLayers[y];
      final bool isAboveSelected = y > selectedLayer;
      final bool ghosted = workbenchOpen && isAboveSelected && isConfirmed;

      if (isConfirmed && !hasGlb) {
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
                depth: (center - camera.camPos).dot(camera.forward),
                draw: (Canvas c2) => _drawQuads(c2, quads),
              ),
            );
          }
        }
      }
      if (building) {
        final double padY = _pedestalTop + y + 0.05;
        for (int r = 0; r < d; r++) {
          for (int c = 0; c < n; c++) {
            if (isConfirmed && puzzle.layers[y][r][c] != null) continue;
            final OreType? draftOre = isConfirmed ? null : draftLayers[y][r][c];
            if (draftOre != null) {
              if (hasGlb) continue;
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
                  depth: (center - camera.camPos).dot(camera.forward),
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
              final bool isMarked = markedLayers[y][r][c];
              final _Vec3 cageCenter = _Vec3(cx, padY + 0.44, cz);
              ops.add(
                _DrawOp(
                  depth:
                      (cageCenter - camera.camPos).dot(camera.forward) + 0.02,
                  draw: (Canvas c2) => _drawHollowSlotCage(
                    c2,
                    <Offset>[b0.offset, b1.offset, b2.offset, b3.offset],
                    <Offset>[t0.offset, t1.offset, t2.offset, t3.offset],
                    active: workbenchOpen && y == selectedLayer,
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
              depth: (errCenter - camera.camPos).dot(camera.forward),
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
                depth: (pos - camera.camPos).dot(camera.forward),
                draw: (Canvas c2) => _drawQuads(c2, quads),
              ),
            );
          }
        }
      }
    }

    // Painter's algorithm back-to-front per voxel cube / pad / debris block
    ops.sort((a, b) {
      final order = a.paintOrder.compareTo(b.paintOrder);
      return order == 0 ? b.depth.compareTo(a.depth) : order;
    });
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

  void _drawHollowSlotCage(
    Canvas canvas,
    List<Offset> b,
    List<Offset> t, {
    required bool active,
    required bool isMarked,
  }) {
    final Path floor = Path()
      ..moveTo(b[0].dx, b[0].dy)
      ..lineTo(b[1].dx, b[1].dy)
      ..lineTo(b[2].dx, b[2].dy)
      ..lineTo(b[3].dx, b[3].dy)
      ..close();

    if (!active) {
      final outline = Paint()
        ..color = const Color(0x757F9AAD)
        ..strokeWidth = 1.0;
      for (int i = 0; i < 4; i++) {
        canvas.drawLine(t[i], t[(i + 1) % 4], outline);
        canvas.drawLine(b[i], b[(i + 1) % 4], outline);
        canvas.drawLine(t[i], b[i], outline);
      }
      return;
    }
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
  const _DrawOp({required this.depth, required this.draw, this.paintOrder = 2});
  final int paintOrder;

  final double depth;
  final void Function(Canvas canvas) draw;
}
