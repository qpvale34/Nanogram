import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../models/nonogram_puzzle.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';
import '../viewer/voxel_canvas_3d.dart' show VoxelCanvas3D;
import '../widgets/placement_result.dart';
import 'free_mesh.dart';
import 'free_model.dart';

enum ViewSide {
  front('Ön', 0, 0),
  right('Sağ', math.pi / 2, 0),
  back('Arka', math.pi, 0),
  left('Sol', -math.pi / 2, 0),
  top('Üst', 0, math.pi / 2),
  bottom('Alt', 0, -math.pi / 2);

  const ViewSide(this.label, this.yaw, this.pitch);
  final String label;
  final double yaw, pitch;
}

class _Camera {
  _Camera(double yaw, double pitch) {
    final c = math.cos(yaw),
        s = math.sin(yaw),
        u = math.sin(pitch),
        v = math.cos(pitch);
    eye = _Vec(s * v, u, c * v);
    right = _Vec(c, 0, -s);
    up = eye.cross(right);
  }
  late final _Vec eye, right, up;
  Offset project(_Vec p) => Offset(p.dot(right), -p.dot(up));
}

class _Vec {
  const _Vec(this.x, this.y, this.z);
  final double x, y, z;
  _Vec operator +(_Vec b) => _Vec(x + b.x, y + b.y, z + b.z);
  _Vec operator -(_Vec b) => _Vec(x - b.x, y - b.y, z - b.z);
  _Vec operator *(double t) => _Vec(x * t, y * t, z * t);
  double dot(_Vec b) => x * b.x + y * b.y + z * b.z;
  _Vec cross(_Vec b) =>
      _Vec(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x);
  _Vec get unit => this * (1 / math.sqrt(dot(this)));
}

// The same projected cage determines visible geometry and pointer hits.
class _Cage {
  _Cage(_Camera camera) {
    const hw = .43;
    const hh = .44;
    final points = [
      for (var i = 0; i < 8; i++)
        camera.project(
          _Vec(
            i.isOdd ? hw : -hw,
            i & 2 == 0 ? -hh : hh,
            i & 4 == 0 ? -hw : hw,
          ),
        ),
    ];
    for (var i = 0; i < 8; i++) {
      if ((i & 1) == 0) {
        wire
          ..moveTo(points[i].dx, points[i].dy)
          ..lineTo(points[i | 1].dx, points[i | 1].dy);
      }
      if ((i & 2) == 0) {
        wire
          ..moveTo(points[i].dx, points[i].dy)
          ..lineTo(points[i | 2].dx, points[i | 2].dy);
      }
      if ((i & 4) == 0) {
        wire
          ..moveTo(points[i].dx, points[i].dy)
          ..lineTo(points[i | 4].dx, points[i | 4].dy);
      }
    }
    for (final (axis, direction) in [
      (1, camera.eye.x),
      (2, camera.eye.y),
      (4, camera.eye.z),
    ]) {
      if (direction.abs() < 1e-7) continue;
      final start = direction > 0 ? axis : 0;
      final a = axis == 1 ? 2 : 1;
      final b = axis == 4 ? 2 : 4;
      faces.add(
        Path()..addPolygon([
          points[start],
          points[start + a],
          points[start + a + b],
          points[start + b],
        ], true),
      );
    }
  }
  final wire = Path();
  final faces = <Path>[];
  bool contains(Offset p) => faces.any((f) => f.contains(p));
}

class _Layer {
  _Layer(this.cell, this.center, this.depth);
  final Cell cell;
  final Offset center;
  final double depth;
}

class FreeProjection {
  FreeProjection(
    Blueprint model,
    Size size,
    double yaw,
    double pitch, {
    double zoom = 1,
    Offset pan = Offset.zero,
  }) : _camera = _Camera(yaw, pitch) {
    _cage = _Cage(_camera);
    Rect? bounds;
    void include(Offset p, double margin) {
      final r = Rect.fromCircle(center: p, radius: margin);
      bounds = bounds?.expandToInclude(r) ?? r;
    }

    var minX = 0, minZ = 0, maxX = 0, maxZ = 0;
    for (final cell in model.cells.keys) {
      final (x, y, z) = cell;
      minX = math.min(minX, x);
      minZ = math.min(minZ, z);
      maxX = math.max(maxX, x);
      maxZ = math.max(maxZ, z);
      final center = _Vec(x.toDouble(), y.toDouble(), z.toDouble());
      final pt = _camera.project(center);
      _layers.add(_Layer(cell, pt, center.dot(_camera.eye)));
      include(pt, .86);
    }
    // The original Sculta slate base is 1.80 wide under a 1.25 gold top.
    // Blend its framing out at steep angles, keeping the grid easy to tap.
    final fit = (1 - (pitch.abs() - 1.05).clamp(0.0, .5) * 2);
    if (fit > 0) {
      List<double> limits(int low, int high) {
        final mid = (low + high) * .5;
        final extent = (high - low + .91) * .5 * 1.8 / 1.25 * fit;
        return [mid - extent, mid + extent];
      }

      for (final x in limits(minX, maxX)) {
        for (final z in limits(minZ, maxZ)) {
          include(_camera.project(_Vec(x, -2.96, z)), .35);
          include(_camera.project(_Vec(x, -.5, z)), .35);
        }
      }
    }
    _layers.sort((a, b) => a.depth.compareTo(b.depth));
    final box = bounds!;
    scale = zoom * math.min(size.width / box.width, size.height / box.height);
    origin = size.center(pan) - box.center * scale;
  }
  final _Camera _camera;
  bool get showBase => _camera.eye.y >= 0 && _camera.eye.y < .87;
  late final _Cage _cage;
  final _layers = <_Layer>[];
  late final Offset origin;
  late final double scale;
  Offset centerOf(Cell cell) =>
      origin + _layers.firstWhere((e) => e.cell == cell).center * scale;
  Cell? pick(Offset local) {
    final p = (local - origin) / scale;
    for (final layer in _layers.reversed) {
      final d = p - layer.center;
      if (d.distanceSquared < .8 && _cage.contains(d)) return layer.cell;
    }
    return null;
  }

  // One shaded vertex batch per distinct material/shape/turn and _camera.
  final _batches = <GlbMeshData, ui.Vertices>{};
  ui.Vertices batch(GlbMeshData mesh, {bool pedestal = false}) =>
      _batches.putIfAbsent(mesh, () {
        double raw(int i) =>
            mesh.vertices[i] * mesh.normRadius + mesh.normCenter[i % 3];
        final points = [
          for (int i = 0; i < mesh.vertices.length; i += 3)
            _Vec(raw(i), raw(i + 1), raw(i + 2)),
        ];
        final xy = points.map(_camera.project).toList();
        final visible = <(int, double, GlbTriangle, Color)>[];
        for (final t in mesh.triangles) {
          final a = points[t.i0], b = points[t.i1], c = points[t.i2];
          final normal = (b - a).cross(c - a);
          if (normal.dot(_camera.eye) <= 1e-10) continue;
          final n = normal.unit;
          final mat = mesh.materials[t.materialIndex];
          final color = mat.studioColor(
            n.dot(_camera.right),
            n.dot(_camera.up),
            n.dot(_camera.eye),
            materialStyle: pedestal ? null : MaterialStyle.metal,
          );
          visible.add((
            mat.trophyPaintOrder(1),
            (a + b + c).dot(_camera.eye),
            t,
            color,
          ));
        }
        visible.sort(
          (a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1),
        );
        final vertices = <Offset>[], colors = <Color>[];
        for (final (_, _, t, color) in visible) {
          vertices
            ..add(xy[t.i0])
            ..add(xy[t.i1])
            ..add(xy[t.i2]);
          colors
            ..add(color)
            ..add(color)
            ..add(color);
        }
        return ui.Vertices(ui.VertexMode.triangles, vertices, colors: colors);
      });
}

class _Scene extends CustomPainter {
  _Scene(
    this.model,
    this.view,
    this.placed,
    this.mesh,
    this.effect,
    this.target,
    this.attempt,
    this.blast,
    this.reduced,
    this.style,
  ) : super(repaint: effect);
  final Blueprint model;
  final FreeProjection view;
  final Set<Cell> placed;
  final FreeMesh mesh;
  final Animation<double> effect;
  final Cell? target;
  final Tool? attempt;
  final bool blast, reduced;
  final PlacementStyle style;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final t = effect.value;
    final bursts = blast && !reduced && t < 1 && target != null;
    if (bursts) {
      final amp = (1 - t) * 10;
      canvas.translate(math.sin(t * 58) * amp, math.cos(t * 47) * amp * .7);
    }
    canvas.translate(view.origin.dx, view.origin.dy);
    canvas.scale(view.scale);
    final batchPaint = Paint()..isAntiAlias = false;
    if (view.showBase) {
      canvas.drawVertices(
        view.batch(mesh.base, pedestal: true),
        ui.BlendMode.dst,
        batchPaint,
      );
    }
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / view.scale;
    final expected = target == null ? null : model.cells[target];
    final attemptedMesh = attempt == null
        ? null
        : expected?.tool == attempt
        ? mesh.pieces[expected]
        : mesh.pieces.entries.firstWhere((e) => e.key.tool == attempt).value;
    for (final layer in view._layers) {
      final active = layer.cell == target && t < 1;
      canvas.save();
      canvas.translate(layer.center.dx, layer.center.dy);
      final preview = layer.cell == target && !blast && attemptedMesh != null;
      if (placed.contains(layer.cell) || preview) {
        if (active && !reduced) {
          final left = 1 - Curves.easeOutCubic.transform(t);
          switch (style) {
            case PlacementStyle.drop:
              canvas.translate(0, -1.2 * left);
            case PlacementStyle.grow:
              canvas.scale(1 - left);
            case PlacementStyle.spiral:
              canvas.rotate(left * math.pi);
              canvas.scale(1 - left * .8);
          }
        }
        final part = preview
            ? attemptedMesh
            : mesh.pieces[model.cells[layer.cell]!]!;
        canvas.drawVertices(view.batch(part), ui.BlendMode.dst, batchPaint);
      } else {
        final error = layer.cell == target && blast;
        edge.color = error ? const Color(0xffff6347) : const Color(0x887F9AAD);
        canvas.drawPath(view._cage.wire, edge);
      }
      canvas.restore();
    }
    canvas.restore();
    if (!bursts) return;
    final fill = Paint();
    final center = view.centerOf(target!);
    final unit = view.scale.clamp(24.0, 65.0);
    final fade = 1 - t;
    final ring = unit * (0.45 + 2.3 * (1 - fade * fade));
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawCircle(
      center,
      ring,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: fade * fade),
            Colors.orange.withValues(alpha: fade * .82),
            const Color(0x00ff4510),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: ring)),
    );
    edge
      ..color = const Color(0xffffd680).withValues(alpha: fade)
      ..strokeWidth = 3 * fade;
    canvas.drawCircle(center, ring, edge);
    // Stable launch directions, with gravity and a shrinking angular silhouette.
    for (int i = 0; i < 18; i++) {
      final direction = i * 2.39996;
      final velocity = Offset.fromDirection(direction, 2.6 + (i % 5) * .8);
      final point = center + (velocity * t + Offset(0, 4 * t * t - t)) * unit;
      final radius = unit * (.07 + .018 * (i % 4)) * fade;
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(direction + t * (i.isEven ? 7 : -9));
      fill.color = i % 3 == 0 ? const Color(0xffffb32e) : attempt!.$1.baseColor;
      canvas.drawRect(Rect.fromLTRB(-radius, -radius, radius, radius), fill);
      fill.color = const Color(0xffffe6af);
      canvas.drawRect(
        Rect.fromLTRB(-radius, -radius, radius, -radius * .54),
        fill,
      );
      canvas.restore();
    }
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          radius: .8,
          colors: [
            Colors.transparent,
            Colors.red.withValues(alpha: fade * .4),
          ],
        ).createShader(bounds),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Scene old) =>
      old.view != view ||
      old.placed != placed ||
      old.target != target ||
      old.mesh != mesh ||
      old.attempt != attempt ||
      old.blast != blast ||
      old.style != style ||
      old.reduced != reduced;
}

class FreeView extends StatefulWidget {
  const FreeView({
    super.key,
    required this.model,
    required this.placed,
    required this.tool,
    required this.onCell,
    this.pendingCell,
    this.explodingCell,
    this.rotating = false,
  });
  final Blueprint model;
  final Set<Cell> placed;
  final Tool? tool;
  final ValueChanged<Cell> onCell;
  final Cell? pendingCell, explodingCell;
  final bool rotating;

  @override
  State<FreeView> createState() => FreeViewState();
}

class FreeViewState extends State<FreeView> with TickerProviderStateMixin {
  late final _effect = AnimationController(
    vsync: this,
    duration: placementDuration,
    value: 1,
  );
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  Cell? _target;
  @override
  void initState() {
    super.initState();
    if (widget.rotating) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    if (VoxelCanvas3D.previewHoldNotifier.value ||
        widget.pendingCell != null ||
        widget.explodingCell != null) {
      _lastTick = elapsed;
      return;
    }
    final delta = ((elapsed - _lastTick).inMicroseconds / 1000000).clamp(
      0.0,
      .1,
    );
    _lastTick = elapsed;
    setState(() {
      _yaw = (_yaw + delta * 2 * math.pi / 28) % (2 * math.pi);
      _projection = null;
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _effect.dispose();
    super.dispose();
  }

  double _yaw = .52, _pitch = .36, _zoom = 1, _startZoom = 1;
  Offset _pan = Offset.zero;
  FreeProjection? _projection;
  Size _size = Size.zero;
  void orient([ViewSide? side]) => setState(() {
    _yaw = side?.yaw ?? 0.52;
    _pitch = side?.pitch ?? 0.36;
    _pan = Offset.zero;
    _zoom = 1;
    _projection = null;
  });
  @override
  void didUpdateWidget(FreeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rotating != oldWidget.rotating) {
      if (widget.rotating) {
        _lastTick = Duration.zero;
        if (!_ticker.isActive) _ticker.start();
      } else {
        _ticker.stop();
      }
    }
    final activeCell = widget.explodingCell ?? widget.pendingCell;
    if (activeCell != null) {
      if (widget.explodingCell != oldWidget.explodingCell ||
          widget.pendingCell != oldWidget.pendingCell) {
        _target = activeCell;
        _effect.duration = widget.explodingCell == null
            ? placementDuration
            : blastDuration;
        _effect.forward(from: 0);
      }
    } else if (oldWidget.pendingCell != null) {
      _target = null;
      _effect.value = 1;
    } else if (oldWidget.model == widget.model &&
        widget.placed.length > oldWidget.placed.length) {
      _target = widget.placed.difference(oldWidget.placed).first;
      _effect.duration = placementDuration;
      _effect.forward(from: 0);
    } else if (oldWidget.explodingCell != null ||
        oldWidget.model != widget.model ||
        widget.placed.length < oldWidget.placed.length) {
      _target = null;
      _effect.value = 1;
    }
    if (oldWidget.model != widget.model) {
      _projection = null;
      _yaw = .52;
      _pitch = .36;
      _pan = Offset.zero;
      _zoom = 1;
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final size = c.biggest;
      if (size.isEmpty) return const SizedBox.shrink();
      if (_size != size) {
        _size = size;
        _projection = null;
      }
      final view = _projection ??= FreeProjection(
        widget.model,
        size,
        _yaw,
        _pitch,
        zoom: _zoom,
        pan: _pan,
      );
      final settings = GameSettingsScope.of(context);
      return FutureBuilder<FreeMesh>(
        key: ValueKey(widget.model),
        future: FreeMesh.load(widget.model),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Model yüklenemedi.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: (_) => _startZoom = _zoom,
            onScaleUpdate: (d) => setState(() {
              if (d.pointerCount > 1) {
                _zoom = (_startZoom * d.scale).clamp(.85, 2.7);
                final delta = _pan + d.focalPointDelta;
                _pan = Offset(
                  delta.dx.clamp(-size.width * .6, size.width * .6),
                  delta.dy.clamp(-size.height * .6, size.height * .6),
                );
              } else {
                _yaw -= d.focalPointDelta.dx * .013;
                _pitch = (_pitch + d.focalPointDelta.dy * .013).clamp(
                  -math.pi / 2,
                  math.pi / 2,
                );
              }
              _projection = null;
            }),
            onTapUp: (d) {
              final cell = view.pick(d.localPosition);
              if (cell != null) widget.onCell(cell);
            },
            child: RepaintBoundary(
              child: CustomPaint(
                size: size,
                painter: _Scene(
                  widget.model,
                  view,
                  widget.placed,
                  snapshot.requireData,
                  _effect,
                  _target,
                  widget.pendingCell != null || widget.explodingCell != null
                      ? widget.tool
                      : null,
                  widget.explodingCell != null,
                  settings.reducedMotion ||
                      MediaQuery.disableAnimationsOf(context),
                  settings.placementStyle,
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
