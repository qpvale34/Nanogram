import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import 'free_model.dart';
import 'solid.dart';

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
    eye = V(s * v, u, c * v);
    right = V(c, 0, -s);
    up = eye.cross(right);
  }
  late final V eye, right, up;
  Offset project(V p) => Offset(p.dot(right), -p.dot(up));
}

class _Surface {
  _Surface(this.path, this.light);
  final Path path;
  final double light;
}

List<_Surface> _surfaces(_Camera camera, BlockShape shape, int yaw) {
  final faces =
      solid(
        shape,
        yaw,
      ).where((face) => face.normal.dot(camera.eye) > 1e-6).toList()..sort(
        (a, b) => a.center.dot(camera.eye).compareTo(b.center.dot(camera.eye)),
      );
  return [
    for (final face in faces)
      _Surface(
        Path()..addPolygon(face.points.map(camera.project).toList(), true),
        face.normal.dot(camera.up) * .35 -
            face.normal.dot(camera.right) * .24 +
            face.normal.dot(camera.eye) * .06,
      ),
  ];
}

void _paintBlock(
  Canvas canvas,
  List<_Surface> faces,
  Color color,
  double scale, {
  required bool built,
  required bool highlight,
}) {
  final fill = Paint(),
      edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
  for (final f in faces) {
    final shade = Color.lerp(
      color,
      f.light > 0 ? Colors.white : Colors.black,
      f.light.abs().clamp(0, .54),
    )!;
    fill.color = built
        ? shade
        : Color.lerp(const Color(0xff101e30), shade, highlight ? 0.45 : .17)!;
    edge.color = built
        ? Color.lerp(shade, Colors.white, .29)!
        : highlight
        ? const Color(0xff77f5ff)
        : const Color(0xff516780);
    edge.strokeWidth =
        (built
            ? 0.55
            : highlight
            ? 1.25
            : .62) /
        scale;
    canvas.drawPath(f.path, fill);
    canvas.drawPath(f.path, edge);
  }
}

class _Layer {
  _Layer(this.cell, this.center, this.depth, this.faces);
  final Cell cell;
  final Offset center;
  final double depth;
  final List<_Surface> faces;
}

// One projected scene for both paint and picking. Geometry is reused until
// the view changes, even when the player changes the selected material.
class FreeProjection {
  FreeProjection(
    Blueprint model,
    Size size,
    double yaw,
    double pitch, {
    double zoom = 1,
    Offset pan = Offset.zero,
  }) {
    final camera = _Camera(yaw, pitch);
    final profiles = <(BlockShape, int), List<_Surface>>{};
    Rect? bounds;
    for (final entry in model.cells.entries) {
      final (x, y, z) = entry.key;
      final center = V(x.toDouble(), y.toDouble(), z.toDouble());
      final (_, shape, turn) = entry.value;
      final faces = profiles.putIfAbsent((
        shape,
        turn,
      ), () => _surfaces(camera, shape, turn));
      final pt = camera.project(center);
      layers.add(_Layer(entry.key, pt, center.dot(camera.eye), faces));
      final rect = Rect.fromCircle(center: pt, radius: .81);
      bounds = bounds?.expandToInclude(rect) ?? rect;
    }
    layers.sort((a, b) => a.depth.compareTo(b.depth));
    final box = bounds!;
    scale = zoom * math.min(size.width / box.width, size.height / box.height);
    origin = size.center(pan) - box.center * scale;
  }
  final layers = <_Layer>[];
  late final Offset origin;
  late final double scale;
  Offset centerOf(Cell cell) =>
      origin + layers.firstWhere((e) => e.cell == cell).center * scale;
  Cell? pick(Offset local) {
    final p = (local - origin) / scale;
    for (final layer in layers.reversed) {
      final delta = p - layer.center;
      if (delta.distanceSquared > .8) continue;
      if (layer.faces.any((f) => f.path.contains(delta))) return layer.cell;
      // The hollow centre of a ring is also a usable touch target.
      if (delta.distanceSquared < .06) return layer.cell;
    }
    return null;
  }
}

class _Scene extends CustomPainter {
  _Scene(this.model, this.view, this.placed, this.tool, this.preview);
  final Blueprint model;
  final FreeProjection view;
  final Set<Cell> placed;
  final Tool? tool;
  final bool preview;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(view.origin.dx, view.origin.dy);
    canvas.scale(view.scale);
    for (final layer in view.layers) {
      final piece = model.cells[layer.cell]!;
      canvas.save();
      canvas.translate(layer.center.dx, layer.center.dy);
      _paintBlock(
        canvas,
        layer.faces,
        piece.$1.baseColor,
        view.scale,
        built: preview || placed.contains(layer.cell),
        highlight: piece.tool == tool,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Scene old) =>
      old.view != view ||
      old.placed != placed ||
      old.tool != tool ||
      old.preview != preview;
}

class PieceIcon extends StatelessWidget {
  const PieceIcon(this.tool, {super.key});
  final Tool tool;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _PiecePainter(tool), size: Size.infinite),
  );
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.tool);
  final Tool tool;
  static final _icons = {
    for (final shape in BlockShape.values)
      shape: _surfaces(_Camera(.43, .34), shape, 0),
  };
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide * .68;
    if (k <= 0) return;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(k);
    _paintBlock(
      canvas,
      _icons[tool.$2]!,
      tool.$1.baseColor,
      k,
      built: true,
      highlight: false,
    );
  }

  @override
  bool shouldRepaint(_PiecePainter old) => old.tool != tool;
}

class FreeView extends StatefulWidget {
  const FreeView({
    super.key,
    required this.model,
    required this.placed,
    required this.tool,
    required this.onCell,
    required this.preview,
  });
  final Blueprint model;
  final Set<Cell> placed;
  final Tool? tool;
  final ValueChanged<Cell> onCell;
  final bool preview;
  @override
  State<FreeView> createState() => FreeViewState();
}

class FreeViewState extends State<FreeView> {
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
          if (cell != null && !widget.preview) widget.onCell(cell);
        },
        child: RepaintBoundary(
          child: CustomPaint(
            size: size,
            painter: _Scene(
              widget.model,
              view,
              widget.placed,
              widget.tool,
              widget.preview,
            ),
          ),
        ),
      );
    },
  );
}
