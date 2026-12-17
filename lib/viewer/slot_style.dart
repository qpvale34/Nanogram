import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class SlotStyleSample extends StatelessWidget {
  const SlotStyleSample({super.key, required this.hex});
  final bool hex;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SamplePainter(hex));
}

class _SamplePainter extends CustomPainter {
  const _SamplePainter(this.hex);
  final bool hex;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide * .63;
    if (scale == 0) return;
    final c = math.cos(.57), s = math.sin(.57);
    final u = math.sin(.39), v = math.cos(.39);
    Offset project(double x, double y, double z) =>
        Offset(x * c - z * s, (x * s + z * c) * u - y * v);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    SlotShape(project, s * v, u, c * v, wire: !hex).paint(canvas, scale / 1.6);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SamplePainter old) => old.hex != hex;
}

// The same projected cage determines visible geometry and pointer hits.
class SlotShape {
  SlotShape(
    Offset Function(double, double, double) project,
    double eyeX,
    double eyeY,
    double eyeZ, {
    bool wire = false,
  }) {
    final hw = wire ? .43 : .455;
    final hh = wire ? .44 : .455;
    final points = [
      for (var i = 0; i < 8; i++)
        project(
          i.isOdd ? hw : -hw,
          i & 2 == 0 ? -hh : hh,
          i & 4 == 0 ? -hw : hw,
        ),
    ];
    if (wire) {
      // Rasterize the twelve edges only once per view, just like the
      // shaded sprite. Retain the vector outline for close inspection.
      for (var i = 0; i < 8; i++) {
        for (final axis in const [1, 2, 4]) {
          if (i & axis == 0) {
            _edges.add(points[i]);
            _edges.add(points[i + axis]);
          }
        }
      }
      return;
    }
    for (final (axis, direction) in [(1, eyeX), (2, eyeY), (4, eyeZ)]) {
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
  void paint(Canvas c, double scale, {bool guide = false}) {
    if (_edges.isNotEmpty) {
      c.drawPoints(
        ui.PointMode.lines,
        _edges,
        Paint()
          ..strokeWidth = 1 / scale
          ..color = guide ? const Color(0xffffc873) : const Color(0x887F9AAD),
      );
      return;
    }
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85 / scale
      ..color = guide ? const Color(0xffffc873) : const Color(0xbb8eafc6);
    final fill = Paint()..color = const Color(0xe011283e);
    for (final face in faces) {
      c.drawPath(face, fill);
      c.drawPath(face, edge);
    }
  }

  final _edges = <Offset>[];
  final faces = <Path>[];
  bool contains(Offset p) => faces.any((f) => f.contains(p));
}

// The orthographic camera gives every empty slot exactly the same silhouette.
// Rasterize one high-density slot per view and submit consecutive slots in
// depth order. A solid piece always breaks the batch to preserve occlusion.
class SlotBatch {
  static bool supports(int count, double scale, double pixelRatio) =>
      count >= 48 && scale * pixelRatio <= 160;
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

  void prepare(SlotShape shape, double scale, double pixelRatio, int count) {
    if (_image != null) return;
    // Supersample both axes. Include padding for the stroke and filtering.
    final pixels = scale * pixelRatio * 2;
    final half = (.80 * pixels + pixelRatio + 2).ceil();
    final extent = 2 * half;
    _unit = 1 / pixels;
    _radius = half * _unit;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder)
      ..translate(half.toDouble(), half.toDouble())
      ..scale(pixels);
    shape.paint(c, scale);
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
