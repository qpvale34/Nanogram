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
  });
  final double width;
  final int count;
  final List<int> regions;
  final List<Color> palette;
  final Color accent;
  final bool tilted;
  final ValueChanged<List<int>>? onSwipe;
  final Widget Function(int index, double side) tile;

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
  );
  final _CameraBasis cam;
  final List<Offset> centers;
  final List<int> regions;
  final List<Color> palette;
  final Color accent;
  final GlbMeshData? mesh;
  final ui.Image? atlas;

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
    canvas.restore();
    canvas.drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * .013
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Colors.white24, tint, Colors.white60],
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
      old.cam.focal != cam.focal ||
      old.cam.up.z != cam.up.z;
}
