import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../models/nonogram_puzzle.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';
import '../viewer/voxel_canvas_3d.dart' show VoxelCanvas3D, VoxelExplosionState;
import '../widgets/placement_result.dart';
import '../widgets/board_gesture.dart';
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
    const hw = .455;
    const hh = .455;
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
  void paint(Canvas c, double scale) {
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85 / scale
      ..color = const Color(0xbb8eafc6);
    final fill = Paint()..color = const Color(0xe011283e);
    for (final face in faces) {
      c.drawPath(face, fill);
      c.drawPath(face, edge);
    }
  }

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
    var left = double.infinity, top = double.infinity;
    var right = double.negativeInfinity, bottom = double.negativeInfinity;
    void include(Offset p, double margin) {
      left = math.min(left, p.dx - margin);
      top = math.min(top, p.dy - margin);
      right = math.max(right, p.dx + margin);
      bottom = math.max(bottom, p.dy + margin);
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
    final box = Rect.fromLTRB(left, top, right, bottom);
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

  // Only index a projection when touched. Preserve the front-to-back order
  // used by the painter, including ties between overlapping pieces.
  int _pickCount = 0;
  late final _buckets = _indexLayers();

  Map<(int, int), List<_Layer>> _indexLayers() {
    final result = <(int, int), List<_Layer>>{};
    for (final layer in _layers.reversed) {
      final p = layer.center;
      for (var x = (p.dx - .9).floor(); x <= (p.dx + .9).floor(); x++) {
        for (var y = (p.dy - .9).floor(); y <= (p.dy + .9).floor(); y++) {
          (result[(x, y)] ??= []).add(layer);
        }
      }
    }
    return result;
  }

  Cell? pick(Offset local) {
    final p = (local - origin) / scale;
    // A tap or the start of an orbit needs only a single hit. Defer the
    // spatial index until this camera actually receives a swipe.
    if (_pickCount++ == 0) {
      for (int i = _layers.length - 1; i >= 0; --i) {
        final layer = _layers[i];
        final dx = p.dx - layer.center.dx, dy = p.dy - layer.center.dy;
        if (dx * dx + dy * dy < .8 && _cage.contains(Offset(dx, dy))) {
          return layer.cell;
        }
      }
      return null;
    }
    final nearby = _buckets[(p.dx.floor(), p.dy.floor())];
    if (nearby == null) return null;
    for (final layer in nearby) {
      final d = p - layer.center;
      if (d.distanceSquared < .8 && _cage.contains(d)) return layer.cell;
    }
    return null;
  }

  // One shaded vertex batch per distinct material/shape/turn and _camera.
  final _batches = <GlbMeshData, ui.Vertices>{};
  ui.Vertices batch(GlbMeshData mesh, {bool pedestal = false}) =>
      _batches.putIfAbsent(
        mesh,
        () => _OrthographicPiece.of(mesh).project(_camera, pedestal),
      );

  void _releaseBatches() {
    for (final batch in _batches.values) {
      batch.dispose();
    }
    _batches.clear();
  }
}

// Mesh coordinates and triangle centers never change as the camera moves.
// Only one batch per distinct ore/shape/turn is needed at a given angle.
class _OrthographicPiece {
  static final _cache = Expando<_OrthographicPiece>();
  static _OrthographicPiece of(GlbMeshData mesh) =>
      _cache[mesh] ??= _OrthographicPiece(mesh);

  _OrthographicPiece(this.mesh) : table = MeshSurfaceTable.of(mesh) {
    double raw(int i) =>
        mesh.vertices[i] * mesh.normRadius + mesh.normCenter[i % 3];
    for (var i = 0; i < mesh.vertices.length; i += 3) {
      points.add(_Vec(raw(i), raw(i + 1), raw(i + 2)));
    }
    for (final face in mesh.triangles) {
      centers.add(points[face.i0] + points[face.i1] + points[face.i2]);
    }
  }
  final GlbMeshData mesh;
  final MeshSurfaceTable table;
  final points = <_Vec>[], centers = <_Vec>[];
  final visible = <int>[];
  late final _depth = Float64List(mesh.triangleCount);
  late final _xy = Float32List(mesh.triangleCount * 6);
  late final _colors = Int32List(mesh.triangleCount * 3);
  late final _light = Uint32List(table.facets.length);
  late final _order = Uint8List(table.facets.length);

  ui.Vertices project(_Camera cam, bool pedestal) {
    final slots = table.surfaces;
    for (var i = 0; i < table.facets.length; i++) {
      final f = table.facets[i];
      final n = _Vec(f.x, f.y, f.z);
      final facing = n.dot(cam.eye);
      if (facing <= 0) {
        _light[i] = 0;
        continue;
      }
      _order[i] = f.material.trophyPaintOrder(1);
      _light[i] = f.material
          .studioColor(
            n.dot(cam.right),
            n.dot(cam.up),
            facing,
            materialStyle: pedestal ? null : MaterialStyle.metal,
          )
          .toARGB32();
    }
    visible.clear();
    for (var i = 0; i < centers.length; i++) {
      if (slots[i] < 0 || _light[slots[i]] == 0) continue;
      _depth[i] = centers[i].dot(cam.eye);
      visible.add(i);
    }
    visible.sort((a, b) {
      final order = _order[slots[a]] - _order[slots[b]];
      return order != 0 ? order : _depth[a].compareTo(_depth[b]);
    });
    int k = 0;
    void emit(int id, int color) {
      final p = points[id];
      _xy[2 * k] = p.dot(cam.right);
      _xy[2 * k + 1] = -p.dot(cam.up);
      _colors[k++] = color;
    }

    for (final i in visible) {
      final t = mesh.triangles[i], color = _light[slots[i]];
      emit(t.i0, color);
      emit(t.i1, color);
      emit(t.i2, color);
    }
    return ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.sublistView(_xy, 0, 2 * k),
      colors: Int32List.sublistView(_colors, 0, k),
    );
  }
}

// At a fixed camera angle the layers before and after the moving piece
// never change. Keep them as vector pictures, preserving occlusion and detail.
class _SceneCache {
  Record? key;
  ui.Picture? behind, ahead;
  final cages = _CageBatch();
  void clear() {
    cages.release();
    behind?.dispose();
    ahead?.dispose();
    behind = ahead = null;
    key = null;
  }

  ui.Picture record(void Function(Canvas) paint) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    return recorder.endRecording();
  }
}

// The orthographic camera gives every empty slot exactly the same silhouette.
// Rasterize one high-density slot per view and submit consecutive slots in
// depth order. A solid piece always breaks the batch to preserve occlusion.
class _CageBatch {
  ui.Image? _image;
  Float32List _transforms = Float32List(0), _rects = Float32List(0);
  final _paint = Paint()..filterQuality = FilterQuality.low;
  int _used = 0;
  double _unit = 1, _radius = 0;

  void release() {
    _image?.dispose();
    _image = null;
    _used = 0;
  }

  void prepare(FreeProjection view, double pixelRatio, int count) {
    if (_image != null) return;
    // Supersample both axes. Include padding for the stroke and filtering.
    final pixels = view.scale * pixelRatio * 2;
    final half = (.80 * pixels + pixelRatio + 2).ceil();
    final extent = 2 * half;
    _unit = 1 / pixels;
    _radius = half * _unit;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder)
      ..translate(half.toDouble(), half.toDouble())
      ..scale(pixels);
    view._cage.paint(c, view.scale);
    final picture = recorder.endRecording();
    _image = picture.toImageSync(extent, extent);
    picture.dispose();
    if (_transforms.length < count * 4) {
      _transforms = Float32List(count * 4);
      _rects = Float32List(count * 4);
    }
    for (var i = 0; i < count * 4; i += 4) {
      _transforms[i] = _unit;
      _rects[i + 2] = _rects[i + 3] = extent.toDouble();
    }
  }

  void add(Offset center) {
    _transforms[_used + 2] = center.dx - _radius;
    _transforms[_used + 3] = center.dy - _radius;
    _used += 4;
  }

  void flush(Canvas canvas) {
    if (_used == 0) return;
    canvas.drawRawAtlas(
      _image!,
      Float32List.sublistView(_transforms, 0, _used),
      Float32List.sublistView(_rects, 0, _used),
      null,
      null,
      null,
      _paint,
    );
    _used = 0;
  }
}

class _Scene extends CustomPainter {
  final _SceneCache cache;
  _Scene(
    this.cache,
    this.model,
    this.projection,
    Listenable camera,
    this.placed,
    this.mesh,
    this.effect,
    this.target,
    this.attempt,
    this.explosion,
    this.reduced,
    this.style,
    this.pixelRatio,
  ) : super(repaint: Listenable.merge([effect, camera]));
  final double pixelRatio;
  final Blueprint model;
  final FreeProjection Function() projection;
  final Set<Cell> placed;
  final FreeMesh mesh;
  final Animation<double> effect;
  final Cell? target;
  final Tool? attempt;
  final VoxelExplosionState? explosion;
  final bool reduced;
  final PlacementStyle style;
  @override
  void paint(Canvas canvas, Size size) {
    final view = projection();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final t = effect.value;
    final event = explosion?.copyWith(progress: t);
    if (event != null && !reduced) {
      final shake = event.shake;
      canvas.translate(shake.dx, shake.dy);
    }
    canvas.save();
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
    final slots = model.cells.length - placed.length;
    final batch = slots >= 48 && view.scale * pixelRatio <= 160
        ? cache.cages
        : null;
    final expected = target == null ? null : model.cells[target];
    final attemptedMesh = attempt == null
        ? null
        : expected?.tool == attempt
        ? mesh.pieces[expected]
        : mesh.pieces.entries.firstWhere((e) => e.key.tool == attempt).value;
    final layers = view._layers;
    final margin = .87 + 18 / view.scale;
    final bounds = Rect.fromLTRB(
      -view.origin.dx / view.scale,
      -view.origin.dy / view.scale,
      (size.width - view.origin.dx) / view.scale,
      (size.height - view.origin.dy) / view.scale,
    ).inflate(margin);
    void drawLayers(Canvas canvas, int start, int end) {
      ui.Picture? cage;
      for (var index = start; index < end; index++) {
        final layer = layers[index];
        if (layer.cell != target && !bounds.contains(layer.center)) continue;
        final active = layer.cell == target && t < 1;
        final preview =
            layer.cell == target && event == null && attemptedMesh != null;
        final filled =
            preview || (placed.isNotEmpty && placed.contains(layer.cell));
        if (!filled && batch != null) {
          batch.prepare(view, pixelRatio, layers.length);
          batch.add(layer.center);
          continue;
        }
        batch?.flush(canvas);
        canvas.save();
        canvas.translate(layer.center.dx, layer.center.dy);
        if (filled) {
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
          cage ??= cache.record((c) => view._cage.paint(c, view.scale));
          canvas.drawPicture(cage);
        }
        canvas.restore();
      }

      batch?.flush(canvas);
      cage?.dispose();
    }

    final key = (view, placed, mesh, target, pixelRatio);
    if (cache.key != key) {
      cache.clear();
      cache.key = key;
    }
    final pivot = target == null
        ? -1
        : layers.indexWhere((l) => l.cell == target);
    if (pivot < 0) {
      drawLayers(canvas, 0, layers.length);
    } else {
      cache.behind ??= cache.record((c) => drawLayers(c, 0, pivot));
      cache.ahead ??= cache.record(
        (c) => drawLayers(c, pivot + 1, layers.length),
      );
      canvas.drawPicture(cache.behind!);
      drawLayers(canvas, pivot, pivot + 1);
      canvas.drawPicture(cache.ahead!);
    }
    canvas.restore();
    if (event != null && t < 1) {
      final eye = view._camera.eye;
      final right = view._camera.right;
      event.paintOrthographic(
        canvas,
        size,
        origin: view.origin,
        scale: view.scale,
        eye: (eye.x, eye.y, eye.z),
        right: (right.x, right.y, right.z),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Scene old) =>
      old.model != model ||
      old.pixelRatio != pixelRatio ||
      old.placed != placed ||
      old.target != target ||
      old.mesh != mesh ||
      old.attempt != attempt ||
      old.explosion != explosion ||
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
    this.onStroke,
    this.pendingCell,
    this.explodingCell,
    this.rotating = false,
  });
  final Blueprint model;
  final Set<Cell> placed;
  final Tool? tool;
  final ValueChanged<Cell> onCell;
  final ValueChanged<List<Cell>>? onStroke;
  final Cell? pendingCell, explodingCell;
  final bool rotating;

  @override
  State<FreeView> createState() => FreeViewState();
}

class FreeViewState extends State<FreeView> with TickerProviderStateMixin {
  final _cache = _SceneCache();
  bool _touching = false;
  late final _effect = AnimationController(
    vsync: this,
    duration: placementDuration,
    value: 1,
  );
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  Cell? _target;
  VoxelExplosionState? _explosion;
  @override
  void initState() {
    super.initState();
    if (widget.rotating) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    if (_touching ||
        VoxelCanvas3D.previewHoldNotifier.value ||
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
    _yaw = (_yaw + delta * 2 * math.pi / 28) % (2 * math.pi);
    _cameraMoved();
  }

  @override
  void dispose() {
    _invalidateView();
    _cache.clear();
    _revision.dispose();
    _ticker.dispose();
    _effect.dispose();
    super.dispose();
  }

  double _yaw = .52, _pitch = .36, _zoom = 1, _startZoom = 1;
  @visibleForTesting
  double get cameraYaw => _yaw;
  Offset _pan = Offset.zero;
  FreeProjection? _projection;
  void _invalidateView() {
    _projection?._releaseBatches();
    _projection = null;
  }

  // Coalesce multiple pointer events into one projection at paint time.
  // Picking uses that same view even when no widget rebuild was needed.
  final _revision = ValueNotifier<int>(0);
  void _cameraMoved() {
    _invalidateView();
    _revision.value++;
  }

  Size _size = Size.zero;
  FreeProjection _view() => _projection ??= FreeProjection(
    widget.model,
    _size,
    _yaw,
    _pitch,
    zoom: _zoom,
    pan: _pan,
  );
  void orient([ViewSide? side]) {
    _yaw = side?.yaw ?? 0.52;
    _pitch = side?.pitch ?? 0.36;
    _pan = Offset.zero;
    _zoom = 1;
    _cameraMoved();
  }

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
    if (widget.explodingCell != oldWidget.explodingCell) {
      final cell = widget.explodingCell;
      _explosion = cell == null
          ? null
          : VoxelExplosionState.create(
              col: cell.$1,
              layer: cell.$2,
              row: cell.$3,
              puzzleSize: 1,
              puzzleDepth: 1,
              progress: 0,
              attemptedOre: widget.tool?.$1,
              expectedOre: widget.model.cells[cell]?.$1,
            );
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
        widget.placed.length == oldWidget.placed.length + 1) {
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
      _touching = false;
      _invalidateView();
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
        _invalidateView();
      }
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
          return BoardGesture<Cell>(
            pick: (point) => _view().pick(point),
            canPaint: (cell) => !widget.placed.contains(cell),
            onPaint: widget.tool == null ? null : widget.onStroke,
            onContact: (down) => _touching = down,
            onCameraStart: (_) => _startZoom = _zoom,
            onCameraUpdate: (d) {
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
              _cameraMoved();
            },
            onTapUp: (d) {
              final cell = _view().pick(d.localPosition);
              if (cell != null) widget.onCell(cell);
            },
            child: RepaintBoundary(
              child: CustomPaint(
                size: size,
                painter: _Scene(
                  _cache,
                  widget.model,
                  _view,
                  _revision,
                  widget.placed,
                  snapshot.requireData,
                  _effect,
                  _target,
                  widget.pendingCell != null || widget.explodingCell != null
                      ? widget.tool
                      : null,
                  _explosion,
                  settings.reducedMotion ||
                      MediaQuery.disableAnimationsOf(context),
                  settings.placementStyle,
                  MediaQuery.devicePixelRatioOf(context),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
