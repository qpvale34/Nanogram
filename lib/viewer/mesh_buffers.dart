part of 'glb_3d_viewer.dart';

/// Retains only the numeric staging buffers. Vertices.raw copies the active
/// spans, so the same buffers can be reused while a picture is recording.
class TriangleBatch {
  Float32List _xy = Float32List(384);
  Int32List _colors = Int32List(192);
  int _count = 0;
  final _paint = Paint()..isAntiAlias = false;

  void add(
    double ax,
    double ay,
    double bx,
    double by,
    double cx,
    double cy,
    int argb,
  ) {
    final i = _count;
    if (i == _colors.length) {
      _xy = Float32List(_xy.length * 2)..setAll(0, _xy);
      _colors = Int32List(_colors.length * 2)..setAll(0, _colors);
    }
    final j = i * 2;
    _xy[j] = ax;
    _xy[j + 1] = ay;
    _xy[j + 2] = bx;
    _xy[j + 3] = by;
    _xy[j + 4] = cx;
    _xy[j + 5] = cy;
    _colors[i] = _colors[i + 1] = _colors[i + 2] = argb;
    _count = i + 3;
  }

  void flush(Canvas canvas) {
    if (_count == 0) return;
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.sublistView(_xy, 0, 2 * _count),
      colors: Int32List.sublistView(_colors, 0, _count),
    );
    canvas.drawVertices(vertices, ui.BlendMode.dst, _paint);
    vertices.dispose();
    _count = 0;
  }
}

class MeshFacet {
  const MeshFacet(this.x, this.y, this.z, this.material);
  final double x, y, z;
  final GlbMaterial material;
  bool get pedestal =>
      material.name == 'slate_matte' || material.name == 'gold_trim';
}

/// Repeated blocks share exact normals and materials. Rotation leaves the
/// mesh-space plane equations unchanged. No quantization or LOD is used.
class MeshSurfaceTable {
  static final _tables = Expando<MeshSurfaceTable>();
  static MeshSurfaceTable of(GlbMeshData mesh) =>
      _tables[mesh] ??= MeshSurfaceTable._(mesh);

  MeshSurfaceTable._(GlbMeshData mesh)
    : surfaces = Int32List(mesh.triangleCount),
      planes = Float64List(mesh.triangleCount) {
    final indices = <(GlbMaterial, double, double, double), int>{};
    final v = mesh.vertices;
    for (var i = 0; i < mesh.triangleCount; i++) {
      final tri = mesh.triangles[i];
      final a = tri.i0 * 3, b = tri.i1 * 3, c = tri.i2 * 3;
      final ux = v[b] - v[a],
          uy = v[b + 1] - v[a + 1],
          uz = v[b + 2] - v[a + 2];
      final vx = v[c] - v[a],
          vy = v[c + 1] - v[a + 1],
          vz = v[c + 2] - v[a + 2];
      final nx = uy * vz - uz * vy,
          ny = uz * vx - ux * vz,
          nz = ux * vy - uy * vx;
      final length = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (length < 1e-6) {
        surfaces[i] = -1;
        continue;
      }
      final x = nx / length, y = ny / length, z = nz / length;
      final mat = mesh.materials[tri.materialIndex];
      surfaces[i] = indices.putIfAbsent((mat, x, y, z), () {
        facets.add(MeshFacet(x, y, z, mat));
        return facets.length - 1;
      });
      planes[i] = x * v[a] + y * v[a + 1] + z * v[a + 2];
    }
  }

  final facets = <MeshFacet>[];
  final Int32List surfaces;
  final Float64List planes;
}

/// Scratch space is owned by the mesh, not by a frame. Projection is per
/// indexed vertex and shading per distinct facet. Sorting uses full depth.
class _MeshProjector {
  _MeshProjector(GlbMeshData mesh)
    : table = MeshSurfaceTable.of(mesh),
      x = Float64List(mesh.vertexCount),
      y = Float64List(mesh.vertexCount),
      z = Float64List(mesh.vertexCount),
      depth = Float64List(mesh.triangleCount);
  static final _cache = Expando<_MeshProjector>();
  static _MeshProjector of(GlbMeshData mesh) =>
      _cache[mesh] ??= _MeshProjector(mesh);

  final MeshSurfaceTable table;
  final Float64List x, y, z, depth;
  late final _eye = Float64List(table.facets.length);
  late final _order = Uint8List(table.facets.length);
  late final _colors = Uint32List(table.facets.length);
  // Split large models into depth ranges within the three pedestal/body
  // passes. Every range is still sorted by exact, unrounded camera depth.
  late final _stride = depth.length > 2500 ? 512 : 1;
  late final _bands = List.generate(_stride * 3, (_) => <int>[]);
  int _byDepth(int a, int b) => depth[a].compareTo(depth[b]);
  final _batch = TriangleBatch();
  final _wire = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = .65
    ..color = Colors.white.withValues(alpha: .22);

  void draw(
    Canvas canvas,
    _GlbPainter scene,
    double cx,
    double cy,
    double scale,
  ) {
    const distance = _GlbPainter.eyeDistance;
    final mesh = scene.mesh;
    final style = scene.materialStyle ?? mesh.materialStyle;
    final cosY = math.cos(scene.yaw), sinY = math.sin(scene.yaw);
    final cosP = math.cos(scene.pitch), sinP = math.sin(scene.pitch);
    final eyeHeight = mesh.normCenter[1] + distance * sinP * mesh.normRadius;

    for (var i = 0; i < table.facets.length; i++) {
      final f = table.facets[i];
      if (scene.hideBase && f.pedestal) {
        _eye[i] = double.negativeInfinity;
        continue;
      }
      final rz = f.x * sinY + f.z * cosY;
      final nz = f.y * sinP + rz * cosP;
      _eye[i] = distance * nz;
      _order[i] = f.material.trophyPaintOrder(eyeHeight);
      _colors[i] = f.material
          .studioColor(
            f.x * cosY - f.z * sinY,
            f.y * cosP - rz * sinP,
            nz,
            materialStyle: f.pedestal ? null : style,
          )
          .toARGB32();
    }

    final v = mesh.vertices;
    for (var i = 0; i < mesh.vertexCount; i++) {
      final j = i * 3;
      final vx = v[j], vy = v[j + 1], vz = v[j + 2];
      final rz = vx * sinY + vz * cosY;
      final d = vy * sinP + rz * cosP;
      final factor = distance / (distance - d);
      x[i] = cx + (vx * cosY - vz * sinY) * scale * factor;
      y[i] = cy - (vy * cosP - rz * sinP) * scale * factor;
      z[i] = d;
    }
    final surfaces = table.surfaces;
    for (final band in _bands) {
      band.clear();
    }
    for (var i = 0; i < mesh.triangleCount; i++) {
      final slot = surfaces[i];
      if (slot < 0 || _eye[slot] <= table.planes[i]) continue;
      final t = mesh.triangles[i];
      depth[i] = (z[t.i0] + z[t.i1] + z[t.i2]) / 3;
      final range = ((depth[i] + 1) * .5 * _stride).floor().clamp(
        0,
        _stride - 1,
      );
      _bands[_order[slot] * _stride + range].add(i);
    }
    final wire = scene.showWireframe ? Path() : null;
    final compare = _byDepth;
    for (final band in _bands) {
      if (band.isEmpty) continue;
      if (band.length > 1) band.sort(compare);
      for (final i in band) {
        final tri = mesh.triangles[i], slot = surfaces[i];
        final a = tri.i0, b = tri.i1, c = tri.i2;
        final color = _colors[slot];
        final finish = table.facets[slot].pedestal ? null : style;
        if (finish == null || finish == MaterialStyle.metal) {
          _batch.add(x[a], y[a], x[b], y[b], x[c], y[c], color);
        } else {
          _batch.flush(canvas);
          final path = Path()
            ..moveTo(x[a], y[a])
            ..lineTo(x[b], y[b])
            ..lineTo(x[c], y[c])
            ..close();
          paintTrophySurface(canvas, path, Color(color), finish);
        }
        if (wire != null) {
          wire
            ..moveTo(x[a], y[a])
            ..lineTo(x[b], y[b])
            ..lineTo(x[c], y[c])
            ..close();
        }
      }
    }
    _batch.flush(canvas);
    if (wire != null) canvas.drawPath(wire, _wire);
  }
}
