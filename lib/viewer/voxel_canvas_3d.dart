import '../widgets/stage_controls.dart';
import '../widgets/board_gesture.dart';
// ignore_for_file: library_private_types_in_public_api

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/nonogram_puzzle.dart';
import '../settings/game_settings.dart';
import 'glb_3d_viewer.dart';
import 'slot_style.dart';

const double _pedestalTop = 0.44;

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

  Offset get shake {
    final amp = (1 - progress) * 10;
    return Offset(
      math.sin(progress * 58) * amp,
      math.cos(progress * 47) * amp * .7,
    );
  }

  /// Hekzagram uses integer cell centers and an orthographic camera.
  void paintOrthographic(
    Canvas canvas,
    Size size, {
    required Offset origin,
    required double scale,
    required (double, double, double) eye,
    required (double, double, double) right,
  }) {
    final normal = _Vec3(eye.$1, eye.$2, eye.$3);
    final horizontal = _Vec3(right.$1, right.$2, right.$3);
    final camera = _CameraBasis(
      camPos: normal * 100 + const _Vec3(0, _pedestalTop + .5, 0),
      forward: normal * -1,
      right: horizontal,
      up: normal.cross(horizontal),
      center: origin,
      focal: scale,
      orthographic: true,
    );
    final renderer = _VoxelRenderer(camera);
    final ops = <_DrawOp>[];
    renderer.addBlast(ops, this, 0, 0);
    ops.sort((a, b) => b.depth.compareTo(a.depth));
    for (final op in ops) {
      op.draw!(canvas);
    }
    renderer.drawWave(canvas, Offset.zero & size, this, 0, 0);
  }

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
    required this.placed,
    required this.pendingCell,
    required this.pendingOre,
    required this.placementProgress,
    required this.completed,
    required this.explosion,
    required this.onPlatformCellTap,
    this.onStroke,
  });

  final NonogramPuzzle puzzle;
  final List<List<OreType?>> placed;
  final (int, int)? pendingCell;
  final OreType? pendingOre;
  final double placementProgress;
  final bool completed;
  final VoxelExplosionState? explosion;
  final void Function(int row, int col) onPlatformCellTap;
  final ValueChanged<List<(int, int)>>? onStroke;

  /// Pauses hidden board rendering while the preview overlay is held.
  static final ValueNotifier<bool> previewHoldNotifier = ValueNotifier<bool>(
    false,
  );

  @override
  State<VoxelCanvas3D> createState() => VoxelCanvas3DState();
}

class VoxelCanvas3DState extends State<VoxelCanvas3D>
    with SingleTickerProviderStateMixin {
  static const double _heroYaw = 0.18;
  static const double _heroPitch = 0.25;
  static const double _minZoom = 0.72;
  static const double _heroZoom = 1.65;
  static const double _maxZoom = _heroZoom * 4;
  final _cache = _BoardCache();
  final _orbit = _Orbit();
  void _moveCamera() {
    if (!_viewportSize.isEmpty) _orbit.move(_buildCameraBasis(_viewportSize));
  }

  bool _touching = false;

  double _yaw = _heroYaw;
  @visibleForTesting
  double get cameraYaw => _yaw;
  double _pitch = _heroPitch;
  double _zoom = _heroZoom;
  double _baseZoom = _heroZoom;
  Offset _pan = Offset.zero;

  bool _hexSlots = false;
  bool _rotating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hexSlots = GameSettingsScope.of(context).hexSlots;
  }

  Map<OreType, GlbMeshData> _blocks = {};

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
    if (widget.completed && !oldWidget.completed) {
      _pan = Offset.zero;
      _zoom = _heroZoom;
    }
    if (widget.puzzle.glbAssetPath != _loadedAssetPath) {
      _touching = false;
      _ticker.stop();
      _rotating = false;
      _yaw = _heroYaw;
      _pitch = _heroPitch;
      _zoom = _heroZoom;
      _pan = Offset.zero;
      _loadGlbMesh();
    }
  }

  Future<void> _loadGlbMesh() async {
    final String assetPath = widget.puzzle.glbAssetPath;
    _loadedAssetPath = assetPath;
    _blocks = {};
    _glbMesh = null;
    _glbTriCells = null;
    _glbWorldVerts = null;
    try {
      final puzzleId = widget.puzzle.id;
      final ores = widget.puzzle.stage <= 3
          ? nanogramOres.take(5)
          : nanogramOres;
      final mesh = await GlbLoader.fromAsset(assetPath);
      final blocks = await Future.wait(
        ores.map((ore) => TrophyBlocks.forOre(ore, puzzleId: puzzleId)),
      );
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
      final triCells = mesh.triangleCells(widget.puzzle.size);
      setState(() {
        _glbMesh = mesh;
        _glbTriCells = triCells;
        _glbWorldVerts = worldVerts;
        _blocks = Map.fromIterables(ores, blocks);
      });
    } catch (_) {
      // Fallback to procedural voxels if GLB fails to load.
    }
  }

  @override
  void dispose() {
    _cache.clear();
    _orbit.dispose();
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (_touching || VoxelCanvas3D.previewHoldNotifier.value) {
      _lastTick = elapsed;
      return;
    }
    final delta = (elapsed - _lastTick).inMicroseconds / 1000000;
    _lastTick = elapsed;
    _yaw = (_yaw + delta * 2 * math.pi / 28) % (2 * math.pi);
    _moveCamera();
  }

  void _toggleRotation() {
    setState(() => _rotating = !_rotating);
    if (_rotating) {
      _lastTick = Duration.zero;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  void resetCamera() {
    _yaw = _heroYaw;
    _pitch = _heroPitch;
    _zoom = _heroZoom;
    _pan = Offset.zero;
    _moveCamera();
  }

  Offset? getPlatformCellScreenCenter(int row, int col, {Size? overrideSize}) {
    final Size size = overrideSize ?? _viewportSize;
    if (size.isEmpty) return null;
    final _CameraBasis cam = _buildCameraBasis(size);
    final double padY = _pedestalTop + row + 0.5;
    final _Vec3 world = _Vec3(col - (widget.puzzle.size - 1) / 2.0, padY, 0);
    final _ProjectedPoint? p = cam.project(world);
    return p?.offset;
  }

  _CameraBasis _buildCameraBasis(Size size) {
    // Even the nearest platform corner must stay in front of the camera
    // when a wide board rotates through a diagonal view.
    final r = math.max(19.0, widget.puzzle.size * 2.1);
    final double focusY = _pedestalTop + widget.puzzle.height * 0.42;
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

    // Fit the editable grid at the starting zoom, then allow close inspection.
    final double width = math.max(1.0, size.width);
    final double height = math.max(
      1.0,
      size.height - (widget.completed ? 50 : 8),
    );
    double focal = double.infinity;
    for (final double y in [
      -2.02,
      -0.42,
      _pedestalTop,
      _pedestalTop + widget.puzzle.height,
    ]) {
      final bool base = y < _pedestalTop;
      final double halfWidth = base
          ? widget.puzzle.size * 0.82
          : widget.puzzle.size / 2;
      final double halfDepth = base ? widget.puzzle.size * 0.82 : 0.5;
      for (final double x in [-halfWidth, halfWidth]) {
        for (final double z in [-halfDepth, halfDepth]) {
          final delta = _Vec3(x, y, z) - camPos;
          final depth = _hexSlots ? 1.0 : delta.dot(forward);
          if (!base || widget.completed) {
            focal = math.min(
              focal,
              width *
                  0.46 *
                  depth /
                  delta.dot(right).abs() /
                  (widget.completed ? 1 : _heroZoom),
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
      orthographic: _hexSlots,
      focal: focal * _zoom,
      center: Offset(width * 0.5 + _pan.dx, height * 0.5 + _pan.dy),
    );
  }

  (int, int)? _pick(_CameraBasis cam, Offset point) {
    final offset = point - cam.center;
    final shift =
        cam.right * (offset.dx / cam.focal) + cam.up * (-offset.dy / cam.focal);
    final origin = cam.orthographic ? cam.camPos + shift : cam.camPos;
    final ray = cam.orthographic ? cam.forward : cam.forward + shift;
    double closest = double.infinity;
    (int, int)? hit;
    // Only visit boxes crossed between the two faces of the board slab.
    final w = widget.puzzle.size;
    final h = widget.puzzle.height;
    int left = 0, right = w - 1, bottom = 0, top = h - 1;
    if (ray.z.abs() > 1e-9) {
      final mid = -origin.z / ray.z;
      final halfDepth = .46 / ray.z.abs();
      final x = origin.x + mid * ray.x + (w - 1) / 2;
      final y = origin.y + mid * ray.y - _pedestalTop - .5;
      final dx = halfDepth * ray.x.abs() + .461;
      final dy = halfDepth * ray.y.abs() + .461;
      left = math.max(0, (x - dx).ceil());
      right = math.min(right, (x + dx).floor());
      bottom = math.max(0, (y - dy).ceil());
      top = math.min(top, (y + dy).floor());
    }
    for (int row = bottom; row <= top; row++) {
      for (int col = left; col <= right; col++) {
        final center = _Vec3(
          col - (widget.puzzle.size - 1) / 2,
          _pedestalTop + row + 0.5,
          0,
        );
        final delta = center - origin;
        double near = 0;
        double far = double.infinity;
        for (final (distance, direction) in [
          (delta.x, ray.x),
          (delta.y, ray.y),
          (delta.z, ray.z),
        ]) {
          const half = 0.46;
          if (direction.abs() < 1e-9) {
            if (distance.abs() > half) {
              far = -1;
              break;
            }
            continue;
          }
          final a = (distance - half) / direction;
          final b = (distance + half) / direction;
          near = math.max(near, math.min(a, b));
          far = math.min(far, math.max(a, b));
        }
        if (near <= far && near < closest) {
          closest = near;
          hit = (row, col);
        }
      }
    }
    return hit;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
        _orbit.current = _buildCameraBasis(_viewportSize);
        final zoomOrigin = _orbit.current.center - _pan;

        Offset shake = Offset.zero;
        if (widget.explosion != null &&
            !GameSettingsScope.of(context).reducedMotion &&
            !MediaQuery.disableAnimationsOf(context)) {
          shake = widget.explosion!.shake;
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: _viewportSize,
                painter: _VoxelBackdropPainter(_orbit),
              ),
            ),
            BoardGesture<(int, int)>(
              key: ValueKey(widget.puzzle.id),
              pick: (point) => _pick(_orbit.current, point),
              canPaint: (cell) => widget.placed[cell.$1][cell.$2] == null,
              onPaint: widget.onStroke,
              onContact: (down) => _touching = down,
              onCameraStart: (ScaleStartDetails details) {
                _baseZoom = _zoom;
              },
              onCameraUpdate: (ScaleUpdateDetails details) {
                if (details.pointerCount >= 2) {
                  final zoom = (_baseZoom * details.scale).clamp(
                    _minZoom,
                    _maxZoom,
                  );
                  final focus = details.localFocalPoint - zoomOrigin;
                  // Keep the cell under the fingers fixed as the scale changes.
                  final pan =
                      focus -
                      (focus - details.focalPointDelta - _pan) * (zoom / _zoom);
                  _zoom = zoom;
                  final limit = math.max(.45, (_zoom - 1) * .5 + .15);
                  final x = _viewportSize.width * limit;
                  final y = _viewportSize.height * limit;
                  _pan = Offset(pan.dx.clamp(-x, x), pan.dy.clamp(-y, y));
                } else {
                  _yaw -= details.focalPointDelta.dx * 0.01;
                  _pitch = (_pitch + details.focalPointDelta.dy * 0.008).clamp(
                    0.12,
                    1.18,
                  );
                }
                _moveCamera();
              },

              onTapUp: (d) {
                final hit = _pick(_orbit.current, d.localPosition);
                if (hit != null) widget.onPlatformCellTap(hit.$1, hit.$2);
              },
              child: RepaintBoundary(
                child: Transform.translate(
                  offset: shake,
                  child: CustomPaint(
                    size: _viewportSize,
                    painter: _VoxelWorldPainter(
                      cache: _cache,
                      puzzle: widget.puzzle,
                      placed: widget.placed,
                      pendingCell: widget.pendingCell,
                      pendingOre: widget.pendingOre,
                      placementProgress: widget.placementProgress,
                      placementStyle: GameSettingsScope.of(context)
                          .placementStyle,
                      reducedMotion: GameSettingsScope.of(context)
                          .reducedMotion,
                      completed: widget.completed,
                      explosion: widget.explosion,
                      pendingBlock: _blocks[widget.pendingOre],
                      orbit: _orbit,
                      pixelRatio: MediaQuery.devicePixelRatioOf(context),
                      glbMesh: _glbMesh,
                      glbTriCells: _glbTriCells,
                      glbWorldVerts: _glbWorldVerts,
                    ),
                  ),
                ),
              ),
            ),
            RotationButton(rotating: _rotating, onTap: _toggleRotation),
          ],
        );
      },
    );
  }
}

// One basis drives the two painters and hit testing. Input events update
// the latest camera, but Flutter schedules at most one paint per frame.
class _Orbit extends ChangeNotifier {
  late _CameraBasis current;
  void move(_CameraBasis next) {
    current = next;
    notifyListeners();
  }
}

class _VoxelBackdropPainter extends CustomPainter {
  _VoxelBackdropPainter(this.orbit)
    : initial = orbit.current,
      super(repaint: orbit);
  final _Orbit orbit;
  final _CameraBasis initial;
  _CameraBasis get camera => orbit.current;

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
  }

  @override
  bool shouldRepaint(covariant _VoxelBackdropPainter oldDelegate) {
    return oldDelegate.initial.camPos.x != camera.camPos.x ||
        oldDelegate.initial.camPos.y != camera.camPos.y ||
        oldDelegate.initial.camPos.z != camera.camPos.z ||
        oldDelegate.initial.focal != camera.focal ||
        oldDelegate.initial.center != camera.center;
  }
}

// Static GLB data and the empty slot outlines share the same projection.
// Keep transforms in doubles until the final conversion to the canvas.
class _BoardGeometry {
  _BoardGeometry(this.mesh)
    : table = MeshSurfaceTable.of(mesh),
      xy = Float64List(mesh.vertexCount * 2),
      updated = Int32List(mesh.vertexCount);

  final GlbMeshData mesh;
  // Group consecutive faces once. While orbiting, only visit ranges for
  // occupied cells and the pedestal, in the exact original mesh order.
  final _runs = <(int, int, int)>[];
  List<List<OreType?>>? _board;
  final _visibleFaces = <int>[];
  List<int> activeFaces(List<int> cells, List<List<OreType?>> placed, int n) {
    if (identical(_board, placed)) return _visibleFaces;
    if (_runs.isEmpty) {
      for (var start = 0; start < cells.length;) {
        final cell = cells[start];
        var end = start + 1;
        while (end < cells.length && cells[end] == cell) {
          end++;
        }
        _runs.add((cell, start, end));
        start = end;
      }
    }
    _board = placed;
    _visibleFaces.clear();
    for (final (cell, start, end) in _runs) {
      if (cell >= 0 && placed[cell ~/ n][cell % n] == null) continue;
      for (var i = start; i < end; ++i) {
        _visibleFaces.add(i);
      }
    }
    return _visibleFaces;
  }

  final MeshSurfaceTable table;
  final Float64List xy;
  final Int32List updated;
  late final _colors = List<Color?>.filled(table.facets.length, null);
  late final _visibility = Float64List(table.facets.length);
  int _revision = 0;
  late _CameraBasis camera;
  late _Vec3 eye;

  void begin(_CameraBasis next) {
    camera = next;
    _revision++;
    _colors.fillRange(0, _colors.length, null);
    final c = mesh.normCenter;
    final p = next.camPos;
    eye =
        _Vec3(
          p.x * .22 - c[0],
          (p.y - _pedestalTop) * .22 + .54 - c[1],
          p.z * .22 - c[2],
        ) *
        (1 / mesh.normRadius);
  }

  void _project(int id, Float64List v) {
    if (updated[id] == _revision) return;
    updated[id] = _revision;
    final j = id * 3;
    final pos = camera.camPos;
    final x = v[j] - pos.x, y = v[j + 1] - pos.y, z = v[j + 2] - pos.z;
    final f = camera.forward, r = camera.right, u = camera.up;
    final depth = camera.orthographic ? 1.0 : x * f.x + y * f.y + z * f.z;
    xy[2 * id] =
        camera.center.dx + (x * r.x + y * r.y + z * r.z) * camera.focal / depth;
    xy[2 * id + 1] =
        camera.center.dy - (x * u.x + y * u.y + z * u.z) * camera.focal / depth;
  }

  _DrawOp? projectFace(int i, Float64List v, MaterialStyle style, Rect clip) {
    final slot = table.surfaces[i];
    if (slot < 0) return null;
    final face = table.facets[slot];
    final mat = face.material;
    final finish = face.pedestal ? null : style;
    var color = _colors[slot];
    if (color == null) {
      final n = _Vec3(face.x, face.y, face.z);
      _visibility[slot] = camera.orthographic
          ? -n.dot(camera.forward)
          : n.dot(eye);
      color = mat.studioColor(
        n.dot(camera.right),
        n.dot(camera.up),
        -n.dot(camera.forward),
        materialStyle: finish,
      );
      if (finish == MaterialStyle.glass) color = color.withValues(alpha: .86);
      _colors[slot] = color;
    }
    if (_visibility[slot] <= (camera.orthographic ? 0.0 : table.planes[i])) {
      return null;
    }
    final tri = mesh.triangles[i];
    final a = tri.i0, b = tri.i1, c = tri.i2;
    _project(a, v);
    _project(b, v);
    _project(c, v);
    final x0 = xy[a * 2],
        y0 = xy[a * 2 + 1],
        x1 = xy[b * 2],
        y1 = xy[b * 2 + 1],
        x2 = xy[c * 2],
        y2 = xy[c * 2 + 1];
    if ((x0 < clip.left && x1 < clip.left && x2 < clip.left) ||
        (x0 > clip.right && x1 > clip.right && x2 > clip.right) ||
        (y0 < clip.top && y1 < clip.top && y2 < clip.top) ||
        (y0 > clip.bottom && y1 > clip.bottom && y2 > clip.bottom)) {
      return null;
    }
    final center =
        _Vec3(
          v[3 * a] + v[3 * b] + v[3 * c],
          v[3 * a + 1] + v[3 * b + 1] + v[3 * c + 1],
          v[3 * a + 2] + v[3 * b + 2] + v[3 * c + 2],
        ) *
        (1.0 / 3.0);
    return _DrawOp(
      paintOrder: mat.trophyPaintOrder(
        (camera.camPos.y - _pedestalTop) * .22 + .54,
      ),
      depth: (center - camera.camPos).dot(camera.forward),
      x0: x0,
      y0: y0,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      color: color,
      style: finish,
    );
  }
}

class _CageLines {
  // Two rings and four uprights, in the same stroke order as the wireframe.
  static const _edges = [
    0,
    1,
    4,
    5,
    0,
    4,
    1,
    2,
    5,
    6,
    1,
    5,
    2,
    3,
    6,
    7,
    2,
    6,
    3,
    0,
    7,
    4,
    3,
    7,
  ];
  Float32List _points = Float32List(0);
  Float32List _lines = Float32List(0);
  final _paint = Paint()..strokeWidth = 1;

  void reserve(int cells) {
    if (_points.length >= 16 * cells) return;
    _points = Float32List(16 * cells);
    _lines = Float32List(48 * cells);
  }

  bool project(int cell, _CameraBasis cam, double cx, double y, Rect clip) {
    final pos = cam.camPos, f = cam.forward, r = cam.right, u = cam.up;
    var out = cell * 16;
    var left = true, right = true, above = true, below = true;
    for (int i = 0; i < 8; i++) {
      final x = cx + (((i + 1) & 2) == 0 ? -.43 : .43) - pos.x;
      final dy = (i < 4 ? y : y + .88) - pos.y;
      final z = ((i & 2) == 0 ? -.43 : .43) - pos.z;
      final depth = x * f.x + dy * f.y + z * f.z;
      if (depth <= .15) return false;
      final px =
          cam.center.dx + (x * r.x + dy * r.y + z * r.z) * cam.focal / depth;
      final py =
          cam.center.dy - (x * u.x + dy * u.y + z * u.z) * cam.focal / depth;
      left = left && px < clip.left;
      right = right && px > clip.right;
      above = above && py < clip.top;
      below = below && py > clip.bottom;
      _points[out++] = px;
      _points[out++] = py;
    }
    return !left && !right && !above && !below;
  }

  // A whole column shares four X/Z pairs. Project those components just
  // once, then add each row's two Y contributions before perspective divide.
  Float64List _columns = Float64List(0);
  int _gridLength = 0;
  void drawGrid(
    Canvas canvas,
    _CameraBasis cam,
    int n,
    int rows,
    Rect clip,
    bool rebuild,
  ) {
    if (rebuild) _prepareGrid(cam, n, rows, clip);
    if (_gridLength > 0) {
      canvas.drawRawPoints(
        ui.PointMode.lines,
        Float32List.sublistView(_lines, 0, _gridLength),
        _paint..color = const Color(0x887F9AAD),
      );
    }
  }

  void _prepareGrid(_CameraBasis cam, int n, int rows, Rect clip) {
    if (_columns.length < 12 * n) _columns = Float64List(12 * n);
    final pos = cam.camPos, f = cam.forward, r = cam.right, u = cam.up;
    final cols = _columns;
    for (var col = 0; col < n; col++) {
      final cx = col - (n - 1) * .5;
      for (var k = 0; k < 4; k++) {
        final x = cx + (((k + 1) & 2) == 0 ? -.43 : .43) - pos.x;
        final z = ((k & 2) == 0 ? -.43 : .43) - pos.z;
        final j = col * 12 + k * 3;
        cols[j] = x * f.x + z * f.z;
        cols[j + 1] = (x * r.x + z * r.z) * cam.focal;
        cols[j + 2] = x * u.x + z * u.z;
      }
    }
    // Cull against the four screen planes before projecting corners.
    // A radius of .76 bounds all eight (.43, .44, .43) offsets.
    final left = (clip.left - cam.center.dx) / cam.focal;
    final right = (clip.right - cam.center.dx) / cam.focal;
    final top = (clip.top - cam.center.dy) / cam.focal;
    final bottom = (clip.bottom - cam.center.dy) / cam.focal;
    double margin(double slope) => .76 * math.sqrt(1 + slope * slope);
    final ml = margin(left),
        mr = margin(right),
        mt = margin(top),
        mb = margin(bottom);
    var used = 0;
    final lines = _lines;
    for (var row = 0; row < rows; row++) {
      final y = _pedestalTop + row + .06;
      final yd0 = (y - pos.y) * f.y, yd1 = (y + .88 - pos.y) * f.y;
      final yu0 = (y - pos.y) * u.y, yu1 = (y + .88 - pos.y) * u.y;
      for (var col = 0; col < n; col++) {
        final dx = col - (n - 1) * .5 - pos.x, dy = y + .44 - pos.y;
        final depth = dx * f.x + dy * f.y - pos.z * f.z;
        final sx = dx * r.x - pos.z * r.z,
            sy = pos.z * u.z - dx * u.x - dy * u.y;
        if (sx < depth * left - ml ||
            sx > depth * right + mr ||
            sy < depth * top - mt ||
            sy > depth * bottom + mb) {
          continue;
        }
        // Write each projected corner directly into its three incident
        // edges. No intermediate point list or per-cell sort on this path.
        for (var k = 0; k < 4; k++) {
          final j = col * 12 + k * 3;
          final d0 = cols[j] + yd0, d1 = cols[j] + yd1;
          final ax = cam.center.dx + cols[j + 1] / d0;
          final bx = cam.center.dx + cols[j + 1] / d1;
          final ay = cam.center.dy - (cols[j + 2] + yu0) * cam.focal / d0;
          final by = cam.center.dy - (cols[j + 2] + yu1) * cam.focal / d1;
          final cur = used + k * 12;
          final prev = used + ((k + 3) & 3) * 12;
          lines[cur] = lines[cur + 8] = lines[prev + 2] = ax;
          lines[cur + 1] = lines[cur + 9] = lines[prev + 3] = ay;
          lines[cur + 4] = lines[cur + 10] = lines[prev + 6] = bx;
          lines[cur + 5] = lines[cur + 11] = lines[prev + 7] = by;
        }
        used += 48;
      }
    }
    _gridLength = used;
  }

  void draw(Canvas canvas, List<_DrawOp> ops, int start, int end) {
    var j = 0;
    for (var i = start; i < end; i++) {
      final offset = ops[i].cage * 16;
      for (final vertex in _edges) {
        final p = offset + vertex * 2;
        _lines[j++] = _points[p];
        _lines[j++] = _points[p + 1];
      }
    }
    canvas.drawRawPoints(
      ui.PointMode.lines,
      Float32List.sublistView(_lines, 0, j),
      _paint..color = ops[start].color,
    );
  }
}

// In parallel projection all empty slots have exactly the same silhouette.
// Reuse the Hekzagram sprite, including its alpha, stroke and face ordering.
class _ShadedGrid {
  final _batch = SlotBatch();
  SlotShape? _shape;
  ui.Picture? _vector;

  void clear() {
    _batch.release();
    _vector?.dispose();
    _vector = null;
    _shape = null;
  }

  SlotShape _slot(_CameraBasis camera) {
    final eye = camera.forward * -1;
    return _shape ??= SlotShape(
      (x, y, z) {
        final p = _Vec3(x, y, z);
        return Offset(p.dot(camera.right), -p.dot(camera.up));
      },
      eye.x,
      eye.y,
      eye.z,
    );
  }

  // In an empty one-cell-deep grid both axes can be traversed far to
  // near. Advancing by the projected basis avoids a sort and a map per slot.
  void drawGrid(
    Canvas canvas,
    _CameraBasis camera,
    double pixelRatio,
    int columns,
    int rows,
    Rect clip,
  ) {
    final scale = camera.focal;
    _batch.prepare(_slot(camera), scale, pixelRatio, columns * rows);
    final dx = camera.forward.x > 0 ? -1.0 : 1.0;
    final dy = camera.forward.y > 0 ? -1.0 : 1.0;
    final first = _Vec3(
      -(columns - 1) * .5 * dx,
      _pedestalTop + .5 + (dy < 0 ? rows - 1 : 0),
      0,
    );
    final start = camera.project(first)!.offset / scale;
    final bounds = Rect.fromLTRB(
      clip.left / scale,
      clip.top / scale,
      clip.right / scale,
      clip.bottom / scale,
    ).inflate(.8);
    for (int i = 0; i < rows; i++) {
      var x = start.dx;
      var y = start.dy - i * dy * camera.up.y;
      for (int j = 0; j < columns; j++) {
        final center = Offset(x, y);
        if (bounds.contains(center)) _batch.add(center);
        x += dx * camera.right.x;
        y -= dx * camera.up.x;
      }
    }
    canvas.save();
    canvas.scale(scale);
    _batch.flush(canvas);
    canvas.restore();
  }

  void draw(
    Canvas canvas,
    _CameraBasis camera,
    double pixelRatio,
    int count,
    List<_DrawOp> ops,
    int start,
    int end,
  ) {
    final scale = camera.focal;
    final shape = _slot(camera);
    final guide = ops[start].color == const Color(0xffffc873);
    canvas.save();
    canvas.scale(scale);
    if (!guide && SlotBatch.supports(count, scale, pixelRatio)) {
      _batch.prepare(shape, scale, pixelRatio, count);
      for (var i = start; i < end; i++) {
        _batch.add(Offset(ops[i].x0 / scale, ops[i].y0 / scale));
      }
      _batch.flush(canvas);
    } else {
      if (!guide && _vector == null) {
        final recorder = ui.PictureRecorder();
        shape.paint(Canvas(recorder), scale);
        _vector = recorder.endRecording();
      }
      for (var i = start; i < end; i++) {
        canvas.save();
        canvas.translate(ops[i].x0 / scale, ops[i].y0 / scale);
        if (guide) {
          shape.paint(canvas, scale, guide: true);
        } else {
          canvas.drawPicture(_vector!);
        }
        canvas.restore();
      }
    }
    canvas.restore();
  }
}

// Cache only the current view. Keep static geometry in depth order so an
// animated block or a particle can pass behind any other part of the model.
class _BoardCache {
  _BoardGeometry? geometry;
  final batch = TriangleBatch();
  final wire = _CageLines();
  final shaded = _ShadedGrid();
  Record? key;
  Record? projection;
  // Keep only the current camera's projected faces while a stroke fills cells.
  // A null entry is uncomputed. Hidden faces use a distinct sentinel.
  static const hidden = _DrawOp(depth: double.infinity);
  List<_DrawOp?> faces = [];
  final _touched = <int>[];
  final cages = <int, _DrawOp>{};
  final fixed = <_DrawOp>[];
  final pictures = <int, ui.Picture>{};
  void clear({
    Record? nextProjection,
    GlbMeshData? mesh,
    _CameraBasis? camera,
  }) {
    if (nextProjection == null || nextProjection != projection) {
      projection = nextProjection;
      shaded.clear();
      if (mesh == null) {
        geometry = null;
      } else {
        if (geometry?.mesh != mesh) geometry = _BoardGeometry(mesh);
        geometry!.begin(camera!);
      }
      final count = mesh?.triangleCount ?? 0;
      if (faces.length == count) {
        for (final i in _touched) {
          faces[i] = null;
        }
      } else {
        faces = List.filled(count, null);
      }
      _touched.clear();
      cages.clear();
    }
    for (final picture in pictures.values) {
      picture.dispose();
    }
    pictures.clear();
    fixed.clear();
    key = null;
  }
}

int _byDepth(_DrawOp a, _DrawOp b) {
  final order = a.paintOrder.compareTo(b.paintOrder);
  return order == 0 ? b.depth.compareTo(a.depth) : order;
}

class _VoxelWorldPainter extends CustomPainter {
  final _BoardCache cache;
  Record get _projectionKey => (
    puzzle,
    completed,
    glbMesh,
    camera.camPos.x,
    camera.camPos.y,
    camera.camPos.z,
    camera.center,
    camera.focal,
    shadedSlots,
    pixelRatio,
  );
  Record get _viewKey =>
      (_projectionKey, placed, pendingCell, explosion != null);
  _VoxelWorldPainter({
    required this.cache,
    required this.puzzle,
    required this.placed,
    required this.pendingCell,
    required this.pendingOre,
    required this.placementProgress,
    required this.placementStyle,
    required this.reducedMotion,
    required this.completed,
    required this.explosion,
    this.pendingBlock,
    required this.orbit,
    required this.pixelRatio,
    this.glbMesh,
    this.glbTriCells,
    this.glbWorldVerts,
  }) : shadedSlots = orbit.current.orthographic,
       super(repaint: orbit);

  final bool shadedSlots;
  final NonogramPuzzle puzzle;
  final List<List<OreType?>> placed;
  final (int, int)? pendingCell;
  final OreType? pendingOre;
  final double placementProgress;
  final PlacementStyle placementStyle;
  final bool reducedMotion;
  final bool completed;
  final VoxelExplosionState? explosion;
  final GlbMeshData? pendingBlock;
  final _Orbit orbit;
  final double pixelRatio;
  _CameraBasis get camera => orbit.current;
  final GlbMeshData? glbMesh;
  final List<int>? glbTriCells;
  final Float64List? glbWorldVerts;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect fullRect = Offset.zero & size;
    final visible = fullRect.inflate(18);

    final renderer = _VoxelRenderer(camera);
    final int n = puzzle.size;
    final int d = puzzle.depth;
    final double halfSpan = (n - 1) / 2.0;
    final double halfDepthSpan = (d - 1) / 2.0;
    final double t = reducedMotion
        ? 1.0
        : Curves.easeOutCubic.transform(placementProgress);
    final double dropY;
    final double scaleFactor;
    final double spiralX;
    final double spiralZ;
    switch (placementStyle) {
      case PlacementStyle.drop:
        dropY = 0.65 * (1 - t);
        scaleFactor = 1.0;
        spiralX = 0.0;
        spiralZ = 0.0;
      case PlacementStyle.grow:
        dropY = 0.0;
        scaleFactor = t;
        spiralX = 0.0;
        spiralZ = 0.0;
      case PlacementStyle.spiral:
        final angle = (1 - t) * math.pi * 2.0;
        final radius = 0.45 * (1 - t);
        spiralX = math.cos(angle) * radius;
        spiralZ = math.sin(angle) * radius;
        dropY = 0.45 * (1 - t);
        scaleFactor = 0.25 + 0.75 * t;
    }
    final key = (_viewKey, size);
    final rebuild = cache.key != key;
    if (rebuild) {
      cache.clear(
        nextProjection: (_projectionKey, size),
        camera: camera,
        mesh: glbMesh,
      );
      if (!camera.orthographic) cache.wire.reserve(n * puzzle.height);
      cache.key = key;
    }
    final moving = <_DrawOp>[];
    final ops = cache.fixed;
    final bool hasGlb =
        glbMesh != null && glbTriCells != null && glbWorldVerts != null;

    if (hasGlb) {
      final List<int> cells = glbTriCells!;
      final Float64List wv = glbWorldVerts!;
      void drawMovingFace(
        GlbTriangle tri,
        GlbMaterial mat,
        List<double> vertices,
        double dx,
        double dropOffset,
        double scale,
        double alpha, {
        double dz = 0.0,
      }) {
        final int i0 = tri.i0 * 3;
        final int i1 = tri.i1 * 3;
        final int i2 = tri.i2 * 3;
        _Vec3 vertex(int i) => _Vec3(
          vertices[i] * scale + dx,
          vertices[i + 1] * scale + dropOffset,
          vertices[i + 2] * scale + dz,
        );
        final v0 = vertex(i0);
        final v1 = vertex(i1);
        final v2 = vertex(i2);
        final normalRaw = (v1 - v0).cross(v2 - v0);
        if (normalRaw.dot(camera.toEye(v0)) <= 0) return;
        final _ProjectedPoint? p0 = camera.project(v0);
        final _ProjectedPoint? p1 = camera.project(v1);
        final _ProjectedPoint? p2 = camera.project(v2);
        if (p0 == null || p1 == null || p2 == null) return;

        if (_outside(p0.offset, p1.offset, p2.offset, visible)) return;
        final normal = normalRaw.normalized();
        final center = (v0 + v1 + v2) * (1.0 / 3.0);
        final Color shaded = mat
            .studioColor(
              normal.dot(camera.right),
              normal.dot(camera.up),
              -normal.dot(camera.forward),
              materialStyle:
                  mat.name == "slate_matte" || mat.name == "gold_trim"
                  ? null
                  : puzzle.materialStyle,
            )
            .withValues(
              alpha:
                  alpha *
                  (puzzle.materialStyle == MaterialStyle.glass &&
                          mat.name != "slate_matte" &&
                          mat.name != "gold_trim"
                      ? 0.86
                      : 1),
            );
        moving.add(
          _DrawOp(
            paintOrder: mat.trophyPaintOrder(
              (camera.camPos.y - _pedestalTop) * 0.22 + 0.54,
            ),
            depth: (center - camera.camPos).dot(camera.forward),
            x0: p0.offset.dx,
            y0: p0.offset.dy,
            x1: p1.offset.dx,
            y1: p1.offset.dy,
            x2: p2.offset.dx,
            y2: p2.offset.dy,
            color: shaded,
            style: mat.name == 'slate_matte' || mat.name == 'gold_trim'
                ? null
                : puzzle.materialStyle,
          ),
        );
      }

      if (rebuild) {
        for (final i in cache.geometry!.activeFaces(cells, placed, n)) {
          final projected = cache.faces[i];
          if (projected != null) {
            if (!identical(projected, _BoardCache.hidden)) ops.add(projected);
            continue;
          }
          final op = cache.geometry!.projectFace(
            i,
            wv,
            puzzle.materialStyle,
            visible,
          );
          cache._touched.add(i);
          cache.faces[i] = op ?? _BoardCache.hidden;
          if (op != null) ops.add(op);
        }
      }
      final pending = pendingCell;
      final block = pendingBlock;
      if (pending != null && block != null && scaleFactor > 0) {
        for (final face in block.triangles) {
          drawMovingFace(
            face,
            block.materials[face.materialIndex],
            block.vertices,
            pending.$2 - halfSpan + spiralX,
            _pedestalTop + pending.$1 + 0.5 + dropY,
            (0.1 * math.sqrt(3) / 0.22) * scaleFactor,
            1,
            dz: spiralZ,
          );
        }
      }
    }

    final empty = placed.every((row) => row.every((ore) => ore == null));
    final guideFirstBlock = puzzle.id == 'heart' && empty;
    // Identical translucent strokes commute. On an empty board only the
    // pedestal needs depth sorting. Keep the general path for animated pieces.
    if (empty &&
        (!camera.orthographic ||
            SlotBatch.supports(n * puzzle.height, camera.focal, pixelRatio)) &&
        !guideFirstBlock &&
        !completed &&
        pendingCell == null &&
        explosion == null) {
      if (rebuild) ops.sort(_byDepth);
      _draw(canvas, ops, 0, ops.length);
      if (camera.orthographic) {
        cache.shaded.drawGrid(
          canvas,
          camera,
          pixelRatio,
          n,
          puzzle.height,
          visible,
        );
      } else {
        cache.wire.drawGrid(canvas, camera, n, puzzle.height, visible, rebuild);
      }
      return;
    }
    for (int y = 0; y < puzzle.height; y++) {
      final padY = _pedestalTop + y + 0.06;
      for (int c = 0; c < n; c++) {
        final pending = pendingCell == (y, c);
        if (!rebuild && !pending) continue;
        final ore = pending ? pendingOre : placed[y][c];
        if (ore != null) {
          if (!hasGlb || (pending && pendingBlock == null)) {
            if (pending && scaleFactor <= 0) continue;
            final center = _Vec3(
              c - halfSpan + (pending ? spiralX : 0),
              _pedestalTop + y + 0.5 + (pending ? dropY : 0),
              pending ? spiralZ : 0,
            );
            final quads = renderer._computeVoxelQuads(
              center: center,
              halfSize: 0.46 * (pending ? scaleFactor : 1.0),
              ore: ore,
              alpha: 1,
              shimmerGold: false,
              drawFlecks: false,
            );
            (pending ? moving : ops).add(
              _DrawOp(
                depth: (center - camera.camPos).dot(camera.forward),
                draw: (canvas) => renderer._drawQuads(canvas, quads),
              ),
            );
          }
          continue;
        }
        if (completed) continue;
        final suggested = guideFirstBlock && y == 0 && c == n ~/ 2;
        final cageId = suggested ? -1 : y * n + c;
        final cached = cache.cages[cageId];
        if (cached != null) {
          ops.add(cached);
          continue;
        }
        final double cx = c - halfSpan;
        final slot = y * n + c;
        final cageCenter = _Vec3(cx, padY + .44, 0);
        Offset center = Offset.zero;
        if (camera.orthographic) {
          center = camera.project(cageCenter)!.offset;
          final radius = camera.focal * .8;
          if (center.dx < visible.left - radius ||
              center.dx > visible.right + radius ||
              center.dy < visible.top - radius ||
              center.dy > visible.bottom + radius) {
            continue;
          }
        } else if (!cache.wire.project(slot, camera, cx, padY, visible)) {
          continue;
        }
        final cage = _DrawOp(
          depth: (cageCenter - camera.camPos).dot(camera.forward) + 0.02,
          cage: slot,
          x0: center.dx,
          y0: center.dy,
          color: suggested ? const Color(0xFFFFC873) : const Color(0x887F9AAD),
        );
        cache.cages[cageId] = cage;
        ops.add(cage);
      }
    }
    if (rebuild) ops.sort(_byDepth);
    if (explosion != null) {
      renderer.addBlast(moving, explosion!, halfSpan, halfDepthSpan);
    }
    if (pendingCell == null && explosion == null) {
      _draw(canvas, ops, 0, ops.length);
      return;
    }
    moving.sort(_byDepth);
    int start = 0;
    for (int i = 0; i < moving.length;) {
      final split = _split(ops, moving[i], start);
      _drawFixed(canvas, start, split);
      start = split;
      final first = i++;
      while (i < moving.length &&
          (start == ops.length || _byDepth(moving[i], ops[start]) < 0)) {
        i++;
      }
      _draw(canvas, moving, first, i);
    }
    _drawFixed(canvas, start, ops.length);
    if (explosion != null) {
      renderer.drawWave(canvas, fullRect, explosion!, halfSpan, halfDepthSpan);
    }
  }

  static bool _outside(Offset a, Offset b, Offset c, Rect r) =>
      (a.dx < r.left && b.dx < r.left && c.dx < r.left) ||
      (a.dy < r.top && b.dy < r.top && c.dy < r.top) ||
      (a.dx > r.right && b.dx > r.right && c.dx > r.right) ||
      (a.dy > r.bottom && b.dy > r.bottom && c.dy > r.bottom);

  int _split(List<_DrawOp> fixed, _DrawOp op, int lo) {
    var hi = fixed.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (_byDepth(fixed[mid], op) <= 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  void _drawFixed(Canvas canvas, int start, int end) {
    const chunk = 64;
    while (start < end) {
      final stop = math.min(end, start + chunk - start % chunk);
      if (stop - start == chunk) {
        final picture = cache.pictures.putIfAbsent(start, () {
          final recorder = ui.PictureRecorder();
          _draw(Canvas(recorder), cache.fixed, start, stop);
          return recorder.endRecording();
        });
        canvas.drawPicture(picture);
      } else {
        _draw(canvas, cache.fixed, start, stop);
      }
      start = stop;
    }
  }

  void _draw(Canvas canvas, List<_DrawOp> ops, int start, int end) {
    if (start == end) return;
    final batch = cache.batch;
    for (int i = start; i < end; i++) {
      final op = ops[i];
      if (op.cage >= 0) {
        batch.flush(canvas);
        final from = i;
        while (i + 1 < end &&
            ops[i + 1].cage >= 0 &&
            ops[i + 1].color == op.color) {
          i++;
        }
        if (camera.orthographic) {
          cache.shaded.draw(
            canvas,
            camera,
            pixelRatio,
            puzzle.size * puzzle.height,
            ops,
            from,
            i + 1,
          );
        } else {
          cache.wire.draw(canvas, ops, from, i + 1);
        }
        continue;
      }
      if (op.draw == null &&
          (op.style == null || op.style == MaterialStyle.metal)) {
        batch.add(
          op.x0,
          op.y0,
          op.x1,
          op.y1,
          op.x2,
          op.y2,
          op.color.toARGB32(),
        );
      } else {
        batch.flush(canvas);
        if (op.draw != null) {
          op.draw!(canvas);
        } else {
          final Path path = Path()
            ..moveTo(op.x0, op.y0)
            ..lineTo(op.x1, op.y1)
            ..lineTo(op.x2, op.y2)
            ..close();
          paintTrophySurface(canvas, path, op.color, op.style);
        }
      }
    }
    batch.flush(canvas);
  }

  @override
  bool shouldRepaint(covariant _VoxelWorldPainter old) =>
      _viewKey != old._viewKey ||
      explosion != old.explosion ||
      pendingOre != old.pendingOre ||
      pendingBlock != old.pendingBlock ||
      placementProgress != old.placementProgress ||
      placementStyle != old.placementStyle ||
      reducedMotion != old.reducedMotion;
}

class _VoxelRenderer {
  const _VoxelRenderer(this.camera);
  final _CameraBasis camera;
  static final _Vec3 _keyLight = const _Vec3(0.55, 0.85, 0.45).normalized();
  static final _Vec3 _rimLight = const _Vec3(-0.65, 0.35, -0.65).normalized();

  void addBlast(
    List<_DrawOp> ops,
    VoxelExplosionState explosion,
    double halfSpan,
    double halfDepthSpan,
  ) {
    final double t = explosion.progress;
    final _Vec3 errCenter = _Vec3(
      explosion.col - halfSpan,
      _pedestalTop + explosion.layer + 0.5,
      explosion.row - halfDepthSpan,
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
      for (final DebrisParticle p in explosion.debris) {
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

  void drawWave(
    Canvas canvas,
    Rect fullRect,
    VoxelExplosionState explosion,
    double halfSpan,
    double halfDepthSpan,
  ) {
    final double t = explosion.progress;
    final _Vec3 errCenter = _Vec3(
      explosion.col - halfSpan,
      _pedestalTop + explosion.layer + 0.5,
      explosion.row - halfDepthSpan,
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
      final _Vec3 toCam = camera.toEye(faceCenter);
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
    this.orthographic = false,
    required this.center,
  });

  final _Vec3 camPos;
  final _Vec3 forward;
  final _Vec3 right;
  final _Vec3 up;
  final double focal;
  final bool orthographic;
  final Offset center;

  _Vec3 toEye(_Vec3 point) => orthographic ? forward * -1 : camPos - point;

  _ProjectedPoint? project(_Vec3 world) {
    final _Vec3 d = world - camPos;
    final double z = orthographic ? 1 : d.dot(forward);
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
  final int cage;
  const _DrawOp({
    this.cage = -1,
    required this.depth,
    this.draw,
    this.paintOrder = 2,
    this.x0 = 0,
    this.y0 = 0,
    this.x1 = 0,
    this.y1 = 0,
    this.x2 = 0,
    this.y2 = 0,
    this.color = const Color(0x00000000),
    this.style,
  });
  final int paintOrder;
  final double depth;
  final void Function(Canvas canvas)? draw;
  final double x0;
  final double y0;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final Color color;
  final MaterialStyle? style;
}
