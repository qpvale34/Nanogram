import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';
import 'free_model.dart';

class FreeMesh {
  FreeMesh._({required this.full, required this.base, required this.pieces});

  final GlbMeshData full;
  final GlbMeshData base;
  final Map<Piece, GlbMeshData> pieces;

  static final Map<Blueprint, Future<FreeMesh>> _modelCache = {};
  static final Map<Tool, Future<GlbMeshData>> _iconCache = {};

  static Future<FreeMesh> load(Blueprint model) {
    // Keep nearby models warm without retaining a whole campaign of meshes.
    final cached = _modelCache.remove(model);
    if (cached != null) return _modelCache[model] = cached;
    if (_modelCache.length >= 4) _modelCache.remove(_modelCache.keys.first);
    late final Future<FreeMesh> pending;
    pending = _build(model).then((mesh) {
      if (identical(_modelCache[model], pending)) {
        _modelCache[model] = SynchronousFuture(mesh);
      }
      return mesh;
    });
    return _modelCache[model] = pending;
  }

  static Future<GlbMeshData> icon(Tool tool) {
    return _iconCache.putIfAbsent(tool, () async {
      final mesh = await _buildPieceMesh(tool.$1, tool.$2, 0);
      _iconCache[tool] = SynchronousFuture(mesh);
      return mesh;
    });
  }

  static Future<FreeMesh> _build(Blueprint model) async {
    final uniquePieces = model.cells.values.toSet();
    final pieceEntries = await Future.wait(
      uniquePieces.map(
        (piece) async => MapEntry(
          piece,
          piece.$3 == 0
              ? await icon(piece.tool)
              : await _buildPieceMesh(piece.$1, piece.$2, piece.$3),
        ),
      ),
    );
    final pieces = Map<Piece, GlbMeshData>.unmodifiable(
      Map.fromEntries(pieceEntries),
    );

    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;
    double minZ = double.infinity;
    double maxZ = double.negativeInfinity;

    for (final entry in model.cells.entries) {
      final cell = entry.key;
      // Fit the pedestal to the footprint, not handles or overhangs.
      if (cell.$2 != 0) continue;
      final mesh = pieces[entry.value]!;
      for (int i = 0; i < mesh.vertexCount; i++) {
        final x = _unnormalizeAxis(mesh, i, 0) + cell.$1;
        final y = _unnormalizeAxis(mesh, i, 1) + cell.$2;
        final z = _unnormalizeAxis(mesh, i, 2) + cell.$3;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        if (z < minZ) minZ = z;
        if (z > maxZ) maxZ = z;
      }
    }

    if (!minX.isFinite) {
      minX = -0.5;
      maxX = 0.5;
      minY = -0.5;
      maxY = 0.5;
      minZ = -0.5;
      maxZ = 0.5;
    }

    final base = await _buildPedestal(
      minModelX: minX,
      maxModelX: maxX,
      minModelY: minY,
      minModelZ: minZ,
      maxModelZ: maxZ,
    );

    final fullVertices = <double>[];
    final fullTriangles = <GlbTriangle>[];
    final fullMaterials = <GlbMaterial>[];

    void appendMesh(GlbMeshData mesh, double dx, double dy, double dz) {
      final vertexOffset = fullVertices.length ~/ 3;
      final materialOffset = fullMaterials.length;
      fullMaterials.addAll(mesh.materials);

      for (int i = 0; i < mesh.vertexCount; i++) {
        final cx = _unnormalizeAxis(mesh, i, 0) + dx;
        final cy = _unnormalizeAxis(mesh, i, 1) + dy;
        final cz = _unnormalizeAxis(mesh, i, 2) + dz;
        fullVertices.add(0.22 * cx);
        fullVertices.add(0.22 * cy + 0.65);
        fullVertices.add(0.22 * cz);
      }

      for (final tri in mesh.triangles) {
        fullTriangles.add(
          GlbTriangle(
            i0: tri.i0 + vertexOffset,
            i1: tri.i1 + vertexOffset,
            i2: tri.i2 + vertexOffset,
            materialIndex: tri.materialIndex + materialOffset,
          ),
        );
      }
    }

    appendMesh(base, 0, 0, 0);
    for (final entry in model.cells.entries) {
      final cell = entry.key;
      final mesh = pieces[entry.value]!;
      appendMesh(
        mesh,
        cell.$1.toDouble(),
        cell.$2.toDouble(),
        cell.$3.toDouble(),
      );
    }

    final full = _normalizeMesh(
      rawVertices: fullVertices,
      triangles: fullTriangles,
      materials: fullMaterials,
    );

    return FreeMesh._(full: full, base: base, pieces: pieces);
  }

  static Future<GlbMeshData> _buildPieceMesh(
    OreType ore,
    BlockShape shape,
    int yaw,
  ) async {
    final source = await GlbLoader.fromAsset(
      'assets/models/free_${shape.name}.glb',
    );
    final oreMesh = await TrophyBlocks.forOre(ore, puzzleId: 'robot');
    final material = oreMesh.materials.first;

    final turns = ((yaw % 4) + 4) % 4;
    final rawVertices = <double>[];
    for (int i = 0; i < source.vertexCount; i++) {
      var x = _unnormalizeAxis(source, i, 0);
      final y = _unnormalizeAxis(source, i, 1);
      var z = _unnormalizeAxis(source, i, 2);
      for (int t = 0; t < turns; t++) {
        final nextX = z;
        final nextZ = -x;
        x = nextX;
        z = nextZ;
      }
      rawVertices.add(x);
      rawVertices.add(y);
      rawVertices.add(z);
    }

    final triangles = source.triangles
        .map(
          (tri) =>
              GlbTriangle(i0: tri.i0, i1: tri.i1, i2: tri.i2, materialIndex: 0),
        )
        .toList(growable: false);

    return _normalizeMesh(
      rawVertices: rawVertices,
      triangles: triangles,
      materials: [material],
    );
  }

  static Future<GlbMeshData> _buildPedestal({
    required double minModelX,
    required double maxModelX,
    required double minModelY,
    required double minModelZ,
    required double maxModelZ,
  }) async {
    final heart = await GlbLoader.fromAsset('assets/models/heart_trophy.glb');
    final materials = <GlbMaterial>[];
    final materialRemap = <int, int>{};

    for (int i = 0; i < heart.materials.length; i++) {
      final name = heart.materials[i].name;
      if (name == 'slate_matte' || name == 'gold_trim') {
        materialRemap[i] = materials.length;
        materials.add(heart.materials[i]);
      }
    }

    final vertexRemap = <int, int>{};
    final origVertices = <double>[];
    final triangles = <GlbTriangle>[];

    double minGoldX = double.infinity;
    double maxGoldX = double.negativeInfinity;
    double maxGoldY = double.negativeInfinity;
    double minGoldZ = double.infinity;
    double maxGoldZ = double.negativeInfinity;

    int mapVertex(int origIndex, bool isGold) {
      final mapped = vertexRemap.putIfAbsent(origIndex, () {
        final idx = origVertices.length ~/ 3;
        origVertices.add(_unnormalizeAxis(heart, origIndex, 0));
        origVertices.add(_unnormalizeAxis(heart, origIndex, 1));
        origVertices.add(_unnormalizeAxis(heart, origIndex, 2));
        return idx;
      });
      if (isGold) {
        final x = origVertices[3 * mapped];
        final y = origVertices[3 * mapped + 1];
        final z = origVertices[3 * mapped + 2];
        if (x < minGoldX) minGoldX = x;
        if (x > maxGoldX) maxGoldX = x;
        if (y > maxGoldY) maxGoldY = y;
        if (z < minGoldZ) minGoldZ = z;
        if (z > maxGoldZ) maxGoldZ = z;
      }
      return mapped;
    }

    for (final tri in heart.triangles) {
      final newMat = materialRemap[tri.materialIndex];
      if (newMat == null) continue;
      final isGold = heart.materials[tri.materialIndex].name == 'gold_trim';
      triangles.add(
        GlbTriangle(
          i0: mapVertex(tri.i0, isGold),
          i1: mapVertex(tri.i1, isGold),
          i2: mapVertex(tri.i2, isGold),
          materialIndex: newMat,
        ),
      );
    }

    final goldCenterX = minGoldX.isFinite ? (minGoldX + maxGoldX) / 2 : 0.0;
    final goldCenterZ = minGoldZ.isFinite ? (minGoldZ + maxGoldZ) / 2 : 0.0;
    final goldHalfX = minGoldX.isFinite
        ? math.max((maxGoldX - minGoldX) / 2, 1e-6)
        : 1.0;
    final goldHalfZ = minGoldZ.isFinite
        ? math.max((maxGoldZ - minGoldZ) / 2, 1e-6)
        : 1.0;
    final goldTopCellY = maxGoldY.isFinite ? (maxGoldY - 0.65) / 0.22 : 0.0;

    final modelCenterX = (minModelX + maxModelX) / 2;
    final modelCenterZ = (minModelZ + maxModelZ) / 2;
    final modelHalfX = math.max((maxModelX - minModelX) / 2, 0.5);
    final modelHalfZ = math.max((maxModelZ - minModelZ) / 2, 0.5);

    final scaleX = modelHalfX / goldHalfX;
    final scaleZ = modelHalfZ / goldHalfZ;
    final yOffset = minModelY - goldTopCellY;

    final cellVertices = <double>[];
    for (int i = 0; i < origVertices.length ~/ 3; i++) {
      final ox = origVertices[3 * i];
      final oy = origVertices[3 * i + 1];
      final oz = origVertices[3 * i + 2];
      cellVertices.add((ox - goldCenterX) * scaleX + modelCenterX);
      cellVertices.add((oy - 0.65) / 0.22 + yOffset);
      cellVertices.add((oz - goldCenterZ) * scaleZ + modelCenterZ);
    }

    return _normalizeMesh(
      rawVertices: cellVertices,
      triangles: triangles,
      materials: materials,
    );
  }

  static double _unnormalizeAxis(GlbMeshData mesh, int vertexIndex, int axis) {
    return mesh.normCenter[axis] +
        mesh.vertices[3 * vertexIndex + axis] * mesh.normRadius;
  }

  static GlbMeshData _normalizeMesh({
    required List<double> rawVertices,
    required List<GlbTriangle> triangles,
    required List<GlbMaterial> materials,
  }) {
    if (rawVertices.isEmpty) {
      return GlbMeshData(
        vertices: const [],
        triangles: triangles,
        materials: materials,
        normCenter: const [0.0, 0.0, 0.0],
        normRadius: 1.0,
        materialStyle: MaterialStyle.metal,
      );
    }

    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;
    double minZ = double.infinity;
    double maxZ = double.negativeInfinity;

    final count = rawVertices.length ~/ 3;
    for (int i = 0; i < count; i++) {
      final x = rawVertices[3 * i];
      final y = rawVertices[3 * i + 1];
      final z = rawVertices[3 * i + 2];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      if (z < minZ) minZ = z;
      if (z > maxZ) maxZ = z;
    }

    final cx = (minX + maxX) / 2;
    final cy = (minY + maxY) / 2;
    final cz = (minZ + maxZ) / 2;

    double maxRadiusSq = 0.0;
    for (int i = 0; i < count; i++) {
      final dx = rawVertices[3 * i] - cx;
      final dy = rawVertices[3 * i + 1] - cy;
      final dz = rawVertices[3 * i + 2] - cz;
      final rSq = dx * dx + dy * dy + dz * dz;
      if (rSq > maxRadiusSq) maxRadiusSq = rSq;
    }

    final radius = maxRadiusSq > 0.0 ? math.sqrt(maxRadiusSq) : 1.0;
    final normalized = List<double>.filled(rawVertices.length, 0.0);
    for (int i = 0; i < count; i++) {
      normalized[3 * i] = (rawVertices[3 * i] - cx) / radius;
      normalized[3 * i + 1] = (rawVertices[3 * i + 1] - cy) / radius;
      normalized[3 * i + 2] = (rawVertices[3 * i + 2] - cz) / radius;
    }

    return GlbMeshData(
      vertices: normalized,
      triangles: triangles,
      materials: materials,
      normCenter: [cx, cy, cz],
      normRadius: radius,
      materialStyle: MaterialStyle.metal,
    );
  }
}
