part of 'voxel_canvas_3d.dart';

/// A horizontal playing surface in the trophy studio. The orthographic
/// projection is shared by the GLB blocks and Flutter's accessible hit boxes.
class VoxelTable extends StatefulWidget {
  const VoxelTable({
    super.key,
    required this.width,
    required this.count,
    required this.regions,
    required this.palette,
    required this.tilted,
    required this.tile,
    required this.onSwipe,
    required this.accent,
    this.skin = 0,
  });
  final double width;
  final int count;
  final List<int> regions;
  final List<Color> palette;
  final Color accent;
  final bool tilted;
  final ValueChanged<List<int>>? onSwipe;
  final Widget Function(int index, double side) tile;
  final int skin;

  @override
  State<VoxelTable> createState() => _VoxelTableState();
}

class _VoxelTableState extends State<VoxelTable> {
  final _orbit = _Orbit();
  ImageStream? _stream;
  ImageInfo? _atlas;
  late final _listener = ImageStreamListener((image, _) {
    _atlas?.dispose();
    setState(() => _atlas = image);
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage('assets/nanodoku/surfaces.png')
        .resolve(createLocalImageConfiguration(context));
    if (_stream?.key == stream.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  Offset? _start;
  Offset? _end;
  final _block = TrophyBlocks.forOre(OreType.ruby);

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _atlas?.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width, n = widget.count;
    final side = w / (n + .22);
    final angle = widget.tilted ? .46 : 0.0;
    final s = math.sin(angle), c = math.cos(angle);
    final h = side * (n * c * _depth + .23 + s * .62);
    final camera = _orbit.current = _CameraBasis(
      camPos: _Vec3(0, c * 10, s * 10),
      forward: _Vec3(0, -c, -s),
      right: const _Vec3(1, 0, 0),
      up: _Vec3(0, s, -c),
      focal: side,
      center: Offset(w / 2, h / 2 - side * s * .31),
    );
    Offset point(int i) => camera.project(
      _Vec3(i % n - (n - 1) / 2, 0, (i ~/ n - (n - 1) / 2) * _depth),
    );
    final centers = List.generate(n * n, point);
    return SizedBox(
      width: w,
      height: h,
      child: GestureDetector(
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: widget.onSwipe == null
            ? null
            : (details) {
                _start = details.localPosition;
                _end = null;
              },
        onPanUpdate: widget.onSwipe == null
            ? null
            : (details) => _end = details.localPosition,
        onPanEnd: widget.onSwipe == null
            ? null
            : (_) {
                final start = _start, end = _end;
                if (start == null || end == null) return;
                int col(Offset p) =>
                    ((p.dx - centers.first.dx) / side).round().clamp(0, n - 1);
                int row(Offset p) =>
                    ((p.dy - centers.first.dy) / (side * c * _depth))
                        .round()
                        .clamp(0, n - 1);
                final first = row(start) * n + col(start);
                final dx = col(end) - col(start), dy = row(end) - row(start);
                final horizontal = dx.abs() >= dy.abs();
                final delta = horizontal ? dx : dy;
                if (delta == 0) return;
                final stride = delta.sign * (horizontal ? 1 : n);
                widget.onSwipe!([
                  for (int k = 0; k <= delta.abs(); k++) first + k * stride,
                ]);
              },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: FutureBuilder<GlbMeshData>(
                    future: _block,
                    builder: (context, snapshot) => CustomPaint(
                      painter: _VoxelBackdropPainter(_orbit),
                      foregroundPainter: _TablePainter(
                        camera,
                        centers,
                        widget.regions,
                        widget.palette,
                        widget.accent,
                        snapshot.data,
                        _atlas?.image,
                        widget.skin,
                      ),
                    ),
                  ),
                ),
              ),
              for (int i = 0; i < centers.length; i++)
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center: centers[i],
                    width: side,
                    height: side * c * _depth,
                  ),
                  child: widget.tile(i, side * .96),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

const _depth = 1.12;

class _TablePainter extends CustomPainter {
  _TablePainter(
    this.cam,
    this.centers,
    this.regions,
    this.palette,
    this.accent,
    this.mesh,
    this.atlas,
    this.skin,
  );
  final _CameraBasis cam;
  final List<Offset> centers;
  final List<int> regions;
  final List<Color> palette;
  final Color accent;
  final GlbMeshData? mesh;
  final ui.Image? atlas;
  final int skin;

  @override
  void paint(Canvas canvas, Size size) {
    final side = cam.focal;
    final frame = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      const Radius.circular(17),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = accent.withValues(alpha: .55),
    );
    // Record the projected mesh once per color, not once per square.
    final stamps = <int, ui.Picture>{};
    for (int i = 0; i < regions.length; i++) {
      final id = regions[i];
      final picture = stamps.putIfAbsent(id, () {
        final recorder = ui.PictureRecorder();
        final local = Canvas(recorder);
        final block = mesh;
        if (block == null) {
          local.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: side * .93,
                height: side * cam.up.z.abs() * .93 * _depth,
              ),
              Radius.circular(side * .1),
            ),
            Paint()..color = palette[id],
          );
        } else {
          _drawBlock(local, block, palette[id], id);
        }
        return recorder.endRecording();
      });
      canvas.save();
      canvas.translate(centers[i].dx, centers[i].dy);
      canvas.drawPicture(picture);
      canvas.restore();
    }
    for (final pic in stamps.values) {
      pic.dispose();
    }
  }

  void _drawBlock(Canvas canvas, GlbMeshData block, Color tint, int id) {
    final mat = GlbMaterial(
      baseColor: tint,
      metallic: const [1, 3, 7].contains(id) ? .94 : .48,
      roughness: .18,
    );
    final table = MeshSurfaceTable.of(block);
    final batch = TriangleBatch();
    final v = block.vertices;
    final scale = .1 * math.sqrt(3) / .22;
    // Keep tops on y=0. Compress the cube height so it reads as a keycap.
    final points = List.generate(v.length ~/ 3, (i) {
      final p = _Vec3(
        v[i * 3] * scale,
        (v[i * 3 + 1] * scale - .1 / .22) * .56,
        v[i * 3 + 2] * scale * _depth,
      );
      return cam.project(p) - cam.center;
    });
    for (int i = 0; i < block.triangles.length; i++) {
      final surface = table.surfaces[i];
      if (surface < 0) continue;
      final normal = table.facets[surface];
      final axis = _Vec3(
        normal.x,
        normal.y / .56,
        normal.z / _depth,
      ).normalized();
      final eye = -axis.dot(cam.forward);
      if (eye <= 0) continue;
      final tri = block.triangles[i];
      final a = points[tri.i0], b = points[tri.i1], c = points[tri.i2];
      final light = mat.studioColor(axis.x, axis.dot(cam.up), eye);
      final color = Color.lerp(light, tint, axis.y > .94 ? .77 : .19)!;
      batch.add(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy, color.toARGB32());
    }
    batch.flush(canvas);
    final image = atlas;
    if (image != null) _finish(canvas, image, id, tint);
  }

  // The bevel belongs to the original GLB. Only the planar inset receives a
  // sampled texture. The little inset in the source prevents mip bleeding.
  void _finish(Canvas canvas, ui.Image image, int id, Color tint) {
    final side = cam.focal;
    final height = side * cam.up.z.abs() * _depth;
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: side * .766,
      height: height * .766,
    );
    final face = RRect.fromRectAndRadius(rect, Radius.circular(side * .035));
    final tile = image.width / 4;
    final source = Rect.fromLTWH(
      id % 4 * tile,
      id ~/ 4 * tile,
      tile,
      tile,
    ).deflate(3);
    canvas.save();
    canvas.clipRRect(face);
    canvas.drawImageRect(
      image,
      source,
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
    _paintSkinOverlay(canvas, rect, side, tint);
    canvas.restore();
    _paintSkinRim(canvas, face, rect, side, tint);
  }

  void _paintSkinOverlay(Canvas canvas, Rect rect, double side, Color tint) {
    switch (skin) {
      case 1:
        // Polished ice: frosted facets and cold highlights.
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0x88FFFFFF),
                Color(0x55B8ECFF),
                Color(0x00000000),
                Color(0x280B3B5C),
              ],
              stops: [0, .28, .64, 1],
            ).createShader(rect),
        );
        final facet = Path()
          ..moveTo(rect.left, rect.top + rect.height * .35)
          ..lineTo(rect.left + rect.width * .42, rect.top)
          ..lineTo(rect.left + rect.width * .68, rect.top)
          ..lineTo(rect.left, rect.top + rect.height * .62)
          ..close();
        canvas.drawPath(facet, Paint()..color = const Color(0x65FFFFFF));
        final facet2 = Path()
          ..moveTo(rect.right, rect.bottom - rect.height * .38)
          ..lineTo(rect.right - rect.width * .44, rect.bottom)
          ..lineTo(rect.right - rect.width * .20, rect.bottom)
          ..lineTo(rect.right, rect.bottom - rect.height * .18)
          ..close();
        canvas.drawPath(facet2, Paint()..color = const Color(0x66C8F2FF));
      case 2:
        // Gold corner studs leave the center clear for notes and cats.
        final stud = Paint()..color = const Color(0xffffe39a);
        for (final x in [-.39, .39]) {
          for (final y in [-.39, .39]) {
            final center = Offset(x * rect.width, y * rect.height);
            canvas.drawCircle(
              center,
              side * .046,
              Paint()..color = const Color(0xffad6b28),
            );
            canvas.drawCircle(center, side * .031, stud);
          }
        }
        // Royal metal: brushed sheen and metallic contrast.
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0x66FFFFFF),
                Color(0x14000000),
                Color(0x28FFE7A3),
                Color(0x401A1205),
              ],
              stops: [0, .35, .62, 1],
            ).createShader(rect),
        );
        final brush = Paint()
          ..strokeWidth = math.max(1.0, side * .012)
          ..color = const Color(0x22FFFFFF);
        for (final f in const [.22, .48, .76]) {
          final y = rect.top + rect.height * f;
          canvas.drawLine(
            Offset(rect.left + rect.width * .06, y),
            Offset(rect.right - rect.width * .06, y),
            brush,
          );
        }
      case 3:
        // Glossy candy: soft gleam and corner dots.
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x55FFFFFF), Color(0x00FFFFFF), Color(0x22FFFFFF)],
              stops: [0, .52, 1],
            ).createShader(rect),
        );
        final stripe = Paint()
          ..strokeWidth = side * .095
          ..color = const Color(0x4dffffff);
        for (final f in [-.64, -.21, .21, .64]) {
          canvas.drawLine(
            Offset(rect.left + rect.width * f, rect.bottom),
            Offset(rect.right + rect.width * f, rect.top),
            stripe,
          );
        }
        final gleamRect = Rect.fromLTWH(
          rect.left + rect.width * .1,
          rect.top + rect.height * .08,
          rect.width * .56,
          rect.height * .24,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(gleamRect, Radius.circular(side * .08)),
          Paint()..color = const Color(0x44FFFFFF),
        );
        final dotPaint = Paint()..color = const Color(0x38FFFFFF);
        final r = side * .032;
        canvas.drawCircle(
          Offset(rect.right - rect.width * .18, rect.top + rect.height * .22),
          r,
          dotPaint,
        );
        canvas.drawCircle(
          Offset(rect.left + rect.width * .2, rect.bottom - rect.height * .2),
          r * .85,
          dotPaint,
        );
        canvas.drawCircle(
          Offset(
            rect.right - rect.width * .22,
            rect.bottom - rect.height * .24,
          ),
          r * .7,
          dotPaint,
        );
      case 4:
        // Midnight stars: subtle cosmic glaze and sparkles.
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x95081028), Color(0x351B2C5E), Color(0x95050918)],
              stops: [0, .5, 1],
            ).createShader(rect),
        );
        _drawSparkle(
          canvas,
          Offset(rect.left + rect.width * .2, rect.top + rect.height * .22),
          side * .055,
        );
        _drawSparkle(
          canvas,
          Offset(rect.right - rect.width * .2, rect.bottom - rect.height * .22),
          side * .045,
        );
        final starDot = Paint()..color = const Color(0xAAFFFFFF);
        canvas.drawCircle(
          Offset(rect.right - rect.width * .22, rect.top + rect.height * .24),
          side * .016,
          starDot,
        );
        canvas.drawCircle(
          Offset(rect.left + rect.width * .24, rect.bottom - rect.height * .2),
          side * .014,
          starDot,
        );
      default:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0x73ffffff),
                Color(0x08ffffff),
                Color(0x00000000),
                Color(0x38031c36),
              ],
              stops: [0, .22, .63, 1],
            ).createShader(rect),
        );
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius) {
    final p = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = math.max(1.0, radius * .24)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      p,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      p,
    );
  }

  void _paintSkinRim(
    Canvas canvas,
    RRect face,
    Rect rect,
    double side,
    Color tint,
  ) {
    final colors = switch (skin) {
      1 => [Colors.white, const Color(0xFFA6E8FF), tint, Colors.white70],
      2 => const [
        Color(0xFFFFE58F),
        Color(0xFFD4AF37),
        Color(0xFF9C7A1E),
        Color(0xFFFFF2B2),
      ],
      3 => [Colors.white, Colors.white54, tint, Colors.white70],
      4 => [
        const Color(0xFFE6EEFF),
        const Color(0x889BB8FF),
        tint,
        const Color(0xAAFFFFFF),
      ],
      _ => [Colors.white, Colors.white24, tint, Colors.white60],
    };
    canvas.drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth =
            side *
            (skin == 2
                ? .047
                : skin == 1
                ? .032
                : .013)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_TablePainter old) =>
      old.mesh != mesh ||
      old.atlas != atlas ||
      old.regions != regions ||
      old.palette != palette ||
      old.accent != accent ||
      old.skin != skin ||
      old.cam.focal != cam.focal ||
      old.cam.up.z != cam.up.z;
}
