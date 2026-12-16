import '../l10n/language.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show SynchronousFuture, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;

import '../models/nonogram_puzzle.dart';

/// Shared surface finish for previews, palette and placed blocks.
void paintTrophySurface(
  Canvas canvas,
  Path path,
  Color color,
  MaterialStyle? style,
) {
  final rect = path.getBounds();
  final paint = Paint()
    ..isAntiAlias = false
    ..color = color;
  if (style == MaterialStyle.glass || style == MaterialStyle.metal) {
    final glass = style == MaterialStyle.glass;
    paint.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(color, Colors.white, glass ? 0.38 : 0.45)!,
        color,
        Color.lerp(color, Colors.white, glass ? 0.16 : 0.17)!,
        Color.lerp(color, Colors.black, 0.25)!,
      ],
      stops: const [0, 0.2, 0.58, 1],
    ).createShader(rect);
  }
  canvas.drawPath(path, paint);
  if (style == null || rect.shortestSide < 3) return;
  if (style == MaterialStyle.glass || style == MaterialStyle.metal) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = style == MaterialStyle.glass ? 0.8 : 0.35
        ..color = Colors.white.withValues(
          alpha: style == MaterialStyle.glass ? 0.10 : 0.08,
        ),
    );
    return;
  }
  canvas.save();
  canvas.clipPath(path);
  final grain = Paint()
    ..color = Colors.black.withValues(alpha: 0.13)
    ..strokeWidth = 0.65;
  for (double y = rect.top + 2; y < rect.bottom; y += 4) {
    if (style == MaterialStyle.wood) {
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y + 1.5), grain);
    } else {
      canvas.drawCircle(
        Offset(rect.left + ((y * 2.37) % rect.width), y),
        0.65,
        grain,
      );
    }
  }
  canvas.restore();
}

class GlbMaterial {
  const GlbMaterial({
    required this.baseColor,
    required this.metallic,
    required this.roughness,
    this.name = '',
  });

  final Color baseColor;
  final double metallic;
  final double roughness;
  final String name;

  // Sculta trophies have two horizontal separating planes. Sorting by face
  // centroid alone lets long plinth triangles cover objects above them.
  int trophyPaintOrder(double eyeHeight) {
    if (name == 'slate_matte') return eyeHeight < 0.35 ? 2 : 0;
    if (name == 'gold_trim') {
      return eyeHeight >= 0.35 && eyeHeight < 0.54 ? 2 : 1;
    }
    return eyeHeight < 0.54 ? 0 : 2;
  }

  Color studioColor(
    double nx,
    double ny,
    double nz, {
    MaterialStyle? materialStyle,
  }) {
    // Light vectors (key + cool rim)
    const double lx = 0.45, ly = 0.78, lz = 0.43;
    const double rx = -0.6, ry = 0.4, rz = -0.7;

    final double keyDiff = math.max(0.0, nx * lx + ny * ly + nz * lz);
    final double rimDiff = math.max(0.0, nx * rx + ny * ry + nz * rz);

    double effMetallic = metallic;
    double effRoughness = roughness;
    if (materialStyle == MaterialStyle.wood) {
      effMetallic = (metallic * 0.25).clamp(0.0, 1.0);
      effRoughness = math.max(roughness, 0.72);
    } else if (materialStyle == MaterialStyle.stone) {
      effMetallic = (metallic * 0.15).clamp(0.0, 1.0);
      effRoughness = math.max(roughness, 0.84);
    } else if (materialStyle == MaterialStyle.metal) {
      effMetallic = math.max(metallic, 0.88);
      effRoughness = math.min(roughness, 0.22);
    } else if (materialStyle == MaterialStyle.glass) {
      effMetallic = 0.18;
      effRoughness = 0.08;
    }

    final double specPower = (1.0 - effRoughness).clamp(0.1, 0.95) * 28.0 + 4.0;
    // Halfway vector for key light + view (0, 0, 1)
    final double hx = lx, hy = ly, hz = lz + 1.0;
    final double hLen = math.sqrt(hx * hx + hy * hy + hz * hz);
    final double ndoth = math.max(0.0, (nx * hx + ny * hy + nz * hz) / hLen);
    final double spec =
        math.pow(ndoth, specPower) * (0.35 + effMetallic * 0.55);

    final double hemi = 0.24 + 0.14 * (ny * 0.5 + 0.5);
    final double intensity = (hemi + keyDiff * 0.72 + rimDiff * 0.22).clamp(
      0.0,
      1.35,
    );

    final Color base = baseColor;
    double rScale = base.r * 255.0;
    double gScale = base.g * 255.0;
    double bScale = base.b * 255.0;
    int alpha = 255;

    final bool isPedestal = name == 'slate_matte' || name == 'gold_trim';
    final double maxC = math.max(base.r, math.max(base.g, base.b));
    final double minC = math.min(base.r, math.min(base.g, base.b));
    final bool isPearlWhite =
        minC > 0.78 && (maxC - minC) < 0.12 && name != 'gold_trim';

    if (!isPedestal && !isPearlWhite && materialStyle != MaterialStyle.glass) {
      // Richer, deeper, more saturated ore colors
      final double avg = (rScale + gScale + bScale) / 3.0;
      const double satBoost = 1.38;
      const double darkScale = 0.76;
      rScale = ((avg + (rScale - avg) * satBoost) * darkScale).clamp(
        0.0,
        255.0,
      );
      gScale = ((avg + (gScale - avg) * satBoost) * darkScale).clamp(
        0.0,
        255.0,
      );
      bScale = ((avg + (bScale - avg) * satBoost) * darkScale).clamp(
        0.0,
        255.0,
      );
    }

    if (materialStyle == MaterialStyle.wood) {
      rScale = (rScale * 1.08 + 14.0).clamp(0.0, 255.0);
      gScale = (gScale * 0.96 + 6.0).clamp(0.0, 255.0);
      bScale = (bScale * 0.82).clamp(0.0, 255.0);
    } else if (materialStyle == MaterialStyle.stone) {
      final avg = (rScale + gScale + bScale) / 3.0;
      rScale = rScale * 0.75 + avg * 0.25;
      gScale = gScale * 0.75 + avg * 0.25;
      bScale = (bScale * 0.75 + avg * 0.25 + 6.0).clamp(0.0, 255.0);
    } else if (materialStyle == MaterialStyle.glass) {
      // Fresnel-like edge glow & translucent facets
      final double fresnel = math
          .pow(1.0 - nz.abs().clamp(0.0, 1.0), 2.0)
          .toDouble();
      final double edgeGlow = fresnel * 95.0 + rimDiff * 40.0;
      rScale = (rScale * 0.85 + edgeGlow * 0.75).clamp(0.0, 255.0);
      gScale = (gScale * 0.92 + edgeGlow * 0.92).clamp(0.0, 255.0);
      bScale = (bScale * 1.08 + edgeGlow * 1.15).clamp(0.0, 255.0);
      alpha = (235 + fresnel * 15 + spec * 10).round().clamp(235, 255);
    }

    final double specMix = (!isPedestal && !isPearlWhite) ? 0.55 : 1.0;
    final int r =
        (rScale * intensity +
                spec * (255.0 * specMix + rScale * (1.0 - specMix)))
            .round()
            .clamp(0, 255);
    final int g =
        (gScale * intensity +
                spec * (245.0 * specMix + gScale * (1.0 - specMix)))
            .round()
            .clamp(0, 255);
    final int b =
        (bScale * intensity +
                spec * (225.0 * specMix + bScale * (1.0 - specMix)))
            .round()
            .clamp(0, 255);

    return Color.fromARGB(alpha, r, g, b);
  }
}

class GlbTriangle {
  const GlbTriangle({
    required this.i0,
    required this.i1,
    required this.i2,
    required this.materialIndex,
  });

  final int i0;
  final int i1;
  final int i2;
  final int materialIndex;
}

class GlbMeshData {
  const GlbMeshData({
    required this.vertices,
    required this.triangles,
    required this.materials,
    this.normCenter = const <double>[0.0, 0.0, 0.0],
    this.normRadius = 1.0,
    this.materialStyle,
  });

  final MaterialStyle? materialStyle;
  final List<double> vertices; // x, y, z interleaved
  final List<GlbTriangle> triangles;
  final List<GlbMaterial> materials;
  final List<double> normCenter; // raw GLB center (cx, cy, cz)
  final double normRadius; // raw GLB maxRadius

  int get vertexCount => vertices.length ~/ 3;
  int get triangleCount => triangles.length;
  int get materialCount => materials.length;
}

class GlbLoader {
  static final _assets = <String, Future<GlbMeshData>>{};
  static Future<GlbMeshData> fromAsset(String assetPath) =>
      _assets.putIfAbsent(assetPath, () async {
        try {
          final mesh = await _readAsset(assetPath);
          _assets[assetPath] = SynchronousFuture(mesh);
          return mesh;
        } catch (_) {
          _assets.remove(assetPath);
          rethrow;
        }
      });

  static Future<GlbMeshData> _readAsset(String assetPath) async {
    final ByteData data = await rootBundle.load(assetPath);
    final mesh = parse(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final matches = kBuiltInPuzzles.where((p) => p.glbAssetPath == assetPath);
    return GlbMeshData(
      vertices: mesh.vertices,
      triangles: mesh.triangles,
      materials: mesh.materials,
      normCenter: mesh.normCenter,
      normRadius: mesh.normRadius,
      materialStyle: matches.isEmpty ? null : matches.first.materialStyle,
    );
  }

  static GlbMeshData parse(Uint8List bytes) {
    final ByteData view = ByteData.sublistView(bytes);
    if (bytes.length < 12) {
      throw const FormatException('GLB file too small');
    }
    final int magic = view.getUint32(0, Endian.little);
    if (magic != 0x46546C67) {
      throw const FormatException('Invalid GLB magic');
    }
    final int version = view.getUint32(4, Endian.little);
    if (version != 2) {
      throw FormatException('Unsupported GLB version: $version');
    }

    int offset = 12;
    Map<String, dynamic>? jsonChunk;
    Uint8List? binChunk;

    while (offset + 8 <= bytes.length) {
      final int chunkLength = view.getUint32(offset, Endian.little);
      final int chunkType = view.getUint32(offset + 4, Endian.little);
      offset += 8;
      if (offset + chunkLength > bytes.length) {
        break;
      }
      final Uint8List chunkData = bytes.sublist(offset, offset + chunkLength);
      if (chunkType == 0x4E4F534A) {
        jsonChunk = jsonDecode(utf8.decode(chunkData)) as Map<String, dynamic>;
      } else if (chunkType == 0x004E4942) {
        binChunk = chunkData;
      }
      offset += chunkLength;
    }

    if (jsonChunk == null || binChunk == null) {
      throw const FormatException('Missing JSON or BIN chunk in GLB');
    }

    final List<dynamic> materialsJson =
        (jsonChunk['materials'] as List<dynamic>?) ?? <dynamic>[];
    final List<GlbMaterial> materials = materialsJson.map((dynamic m) {
      final Map<String, dynamic> mat = m as Map<String, dynamic>;
      final Map<String, dynamic> pbr =
          (mat['pbrMetallicRoughness'] as Map<String, dynamic>?) ??
          <String, dynamic>{};
      final List<dynamic> factor =
          (pbr['baseColorFactor'] as List<dynamic>?) ??
          <dynamic>[0.8, 0.8, 0.8, 1.0];
      final double r = _linearToSrgb((factor[0] as num).toDouble());
      final double g = _linearToSrgb((factor[1] as num).toDouble());
      final double b = _linearToSrgb((factor[2] as num).toDouble());
      final double a = factor.length > 3 ? (factor[3] as num).toDouble() : 1.0;
      return GlbMaterial(
        name: mat['name'] as String? ?? '',
        baseColor: Color.fromRGBO(
          (r * 255).round().clamp(0, 255),
          (g * 255).round().clamp(0, 255),
          (b * 255).round().clamp(0, 255),
          a.clamp(0.0, 1.0),
        ),
        metallic: ((pbr['metallicFactor'] as num?) ?? 0.0).toDouble(),
        roughness: ((pbr['roughnessFactor'] as num?) ?? 0.5).toDouble(),
      );
    }).toList();

    if (materials.isEmpty) {
      materials.add(
        const GlbMaterial(
          baseColor: Color(0xFFCCCCCC),
          metallic: 0.0,
          roughness: 0.5,
        ),
      );
    }

    final List<dynamic> bufferViews =
        (jsonChunk['bufferViews'] as List<dynamic>?) ?? <dynamic>[];
    final List<dynamic> accessors =
        (jsonChunk['accessors'] as List<dynamic>?) ?? <dynamic>[];
    final List<dynamic> meshes =
        (jsonChunk['meshes'] as List<dynamic>?) ?? <dynamic>[];
    final List<dynamic> nodes =
        (jsonChunk['nodes'] as List<dynamic>?) ?? <dynamic>[];

    final List<double> allVertices = <double>[];
    final List<GlbTriangle> allTriangles = <GlbTriangle>[];

    void processMesh(
      int meshIndex,
      List<double> translation,
      List<double> scale,
    ) {
      final Map<String, dynamic> mesh =
          meshes[meshIndex] as Map<String, dynamic>;
      final List<dynamic> primitives =
          (mesh['primitives'] as List<dynamic>?) ?? <dynamic>[];

      for (final dynamic primDyn in primitives) {
        final Map<String, dynamic> prim = primDyn as Map<String, dynamic>;
        final Map<String, dynamic> attrs =
            (prim['attributes'] as Map<String, dynamic>?) ??
            <String, dynamic>{};
        final int? posAccIdx = attrs['POSITION'] as int?;
        if (posAccIdx == null) continue;

        final int baseVertexOffset = allVertices.length ~/ 3;
        final List<double> positions = _readVec3Accessor(
          accessors[posAccIdx] as Map<String, dynamic>,
          bufferViews,
          binChunk!,
        );
        for (int i = 0; i < positions.length; i += 3) {
          allVertices.add(positions[i] * scale[0] + translation[0]);
          allVertices.add(positions[i + 1] * scale[1] + translation[1]);
          allVertices.add(positions[i + 2] * scale[2] + translation[2]);
        }

        final int matIdx = ((prim['material'] as int?) ?? 0).clamp(
          0,
          materials.length - 1,
        );
        final int? idxAccIdx = prim['indices'] as int?;
        if (idxAccIdx != null) {
          final List<int> indices = _readScalarIntAccessor(
            accessors[idxAccIdx] as Map<String, dynamic>,
            bufferViews,
            binChunk,
          );
          for (int i = 0; i + 2 < indices.length; i += 3) {
            allTriangles.add(
              GlbTriangle(
                i0: baseVertexOffset + indices[i],
                i1: baseVertexOffset + indices[i + 1],
                i2: baseVertexOffset + indices[i + 2],
                materialIndex: matIdx,
              ),
            );
          }
        } else {
          final int count = positions.length ~/ 3;
          for (int i = 0; i + 2 < count; i += 3) {
            allTriangles.add(
              GlbTriangle(
                i0: baseVertexOffset + i,
                i1: baseVertexOffset + i + 1,
                i2: baseVertexOffset + i + 2,
                materialIndex: matIdx,
              ),
            );
          }
        }
      }
    }

    if (nodes.isNotEmpty) {
      for (final dynamic nodeDyn in nodes) {
        final Map<String, dynamic> node = nodeDyn as Map<String, dynamic>;
        final int? meshIdx = node['mesh'] as int?;
        if (meshIdx == null) continue;
        final List<dynamic>? t = node['translation'] as List<dynamic>?;
        final List<dynamic>? s = node['scale'] as List<dynamic>?;
        final List<double> translation = t != null
            ? <double>[
                (t[0] as num).toDouble(),
                (t[1] as num).toDouble(),
                (t[2] as num).toDouble(),
              ]
            : <double>[0.0, 0.0, 0.0];
        final List<double> scale = s != null
            ? <double>[
                (s[0] as num).toDouble(),
                (s[1] as num).toDouble(),
                (s[2] as num).toDouble(),
              ]
            : <double>[1.0, 1.0, 1.0];
        processMesh(meshIdx, translation, scale);
      }
    } else {
      for (int i = 0; i < meshes.length; i++) {
        processMesh(i, <double>[0.0, 0.0, 0.0], <double>[1.0, 1.0, 1.0]);
      }
    }

    // Center mesh at origin and normalize scale so max bounding radius = 1.0
    double cx = 0.0, cy = 0.0, cz = 0.0, maxRadius = 1.0;
    if (allVertices.isNotEmpty) {
      double minX = double.infinity,
          minY = double.infinity,
          minZ = double.infinity;
      double maxX = -double.infinity,
          maxY = -double.infinity,
          maxZ = -double.infinity;
      for (int i = 0; i < allVertices.length; i += 3) {
        final double x = allVertices[i];
        final double y = allVertices[i + 1];
        final double z = allVertices[i + 2];
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (z < minZ) minZ = z;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
        if (z > maxZ) maxZ = z;
      }
      cx = (minX + maxX) * 0.5;
      cy = (minY + maxY) * 0.5;
      cz = (minZ + maxZ) * 0.5;
      maxRadius = 0.0;
      for (int i = 0; i < allVertices.length; i += 3) {
        allVertices[i] -= cx;
        allVertices[i + 1] -= cy;
        allVertices[i + 2] -= cz;
        final double r = math.sqrt(
          allVertices[i] * allVertices[i] +
              allVertices[i + 1] * allVertices[i + 1] +
              allVertices[i + 2] * allVertices[i + 2],
        );
        if (r > maxRadius) maxRadius = r;
      }
      if (maxRadius > 1e-6) {
        final double inv = 1.0 / maxRadius;
        for (int i = 0; i < allVertices.length; i++) {
          allVertices[i] *= inv;
        }
      }
    }

    return GlbMeshData(
      vertices: allVertices,
      triangles: allTriangles,
      materials: materials,
      normCenter: <double>[cx, cy, cz],
      normRadius: maxRadius,
    );
  }

  static double _linearToSrgb(double c) {
    if (c <= 0.0031308) return c * 12.92;
    return 1.055 * math.pow(c, 1.0 / 2.4) - 0.055;
  }

  static List<double> _readVec3Accessor(
    Map<String, dynamic> accessor,
    List<dynamic> bufferViews,
    Uint8List binChunk,
  ) {
    final int bvIndex = accessor['bufferView'] as int;
    final Map<String, dynamic> bv =
        bufferViews[bvIndex] as Map<String, dynamic>;
    final int byteOffset =
        ((bv['byteOffset'] as int?) ?? 0) +
        ((accessor['byteOffset'] as int?) ?? 0);
    final int stride = (bv['byteStride'] as int?) ?? 12;
    final int count = accessor['count'] as int;
    final ByteData view = ByteData.sublistView(binChunk);
    final List<double> out = List<double>.filled(count * 3, 0.0);
    for (int i = 0; i < count; i++) {
      final int off = byteOffset + i * stride;
      out[i * 3] = view.getFloat32(off, Endian.little);
      out[i * 3 + 1] = view.getFloat32(off + 4, Endian.little);
      out[i * 3 + 2] = view.getFloat32(off + 8, Endian.little);
    }
    return out;
  }

  static List<int> _readScalarIntAccessor(
    Map<String, dynamic> accessor,
    List<dynamic> bufferViews,
    Uint8List binChunk,
  ) {
    final int bvIndex = accessor['bufferView'] as int;
    final Map<String, dynamic> bv =
        bufferViews[bvIndex] as Map<String, dynamic>;
    final int byteOffset =
        ((bv['byteOffset'] as int?) ?? 0) +
        ((accessor['byteOffset'] as int?) ?? 0);
    final int componentType = accessor['componentType'] as int;
    final int count = accessor['count'] as int;
    final ByteData view = ByteData.sublistView(binChunk);
    final List<int> out = List<int>.filled(count, 0);
    for (int i = 0; i < count; i++) {
      if (componentType == 5123) {
        out[i] = view.getUint16(byteOffset + i * 2, Endian.little);
      } else if (componentType == 5125) {
        out[i] = view.getUint32(byteOffset + i * 4, Endian.little);
      } else if (componentType == 5121) {
        out[i] = view.getUint8(byteOffset + i);
      }
    }
    return out;
  }
}

// The shared Stage 1 Sculta molds use 0.20-unit blocks on a 0.22-unit pitch.
extension TrophyGrid on GlbMeshData {
  int stageCellForTriangle(GlbTriangle triangle, {int gridSize = 5}) {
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

    const pitch = 0.22;
    final half = gridSize ~/ 2;
    const baseY = 0.65;
    final col = (rawCenter(0) / pitch).round() + half;
    final row = ((rawCenter(1) - baseY) / pitch).round();
    return row * gridSize + col;
  }
}

/// Extract a single original beveled block for both the palette and the
/// placement animation. The crown's centre ruby uses its own finish.
class TrophyBlocks {
  static final _blocks = <(OreType, String?), Future<GlbMeshData>>{};
  static Future<GlbMeshData> forOre(OreType ore, {String? puzzleId}) {
    final crownRuby = ore == OreType.ruby && puzzleId == 'crown';
    return _blocks.putIfAbsent((ore, puzzleId), () async {
      final (model, material) = switch (ore) {
        OreType.ruby =>
          crownRuby ? ('crown', 'ruby_gem') : ('heart', 'ruby_gloss'),
        OreType.gold => ('crown', 'crown_gold'),
        OreType.sapphire => ('crown', 'sapphire_gem'),
        OreType.emerald => ('crystal', 'emerald_gloss'),
        OreType.obsidian ||
        OreType.amethyst ||
        OreType.amber ||
        OreType.turquoise ||
        OreType.pearl ||
        OreType.rose ||
        OreType.copper ||
        OreType.jade ||
        OreType.silver ||
        OreType.garnet => ('heart', 'ruby_gloss'),
      };
      final puzzle = kBuiltInPuzzles.where((p) => p.id == puzzleId).firstOrNull;
      final usePuzzle =
          puzzle != null && puzzle.requiredOreCounts.containsKey(ore);
      final asset = usePuzzle
          ? puzzle.glbAssetPath
          : 'assets/models/${model}_trophy.glb';
      final source = await GlbLoader.fromAsset(asset);
      final gridSize = usePuzzle ? puzzle.size : 5;
      final faces = source.triangles.where((face) {
        if (!usePuzzle) {
          return source.materials[face.materialIndex].name == material;
        }
        final cell = source.stageCellForTriangle(face, gridSize: gridSize);
        return cell >= 0 &&
            puzzle.layers[cell ~/ gridSize].single[cell % gridSize] == ore;
      }).toList();
      final cell = source.stageCellForTriangle(faces.first, gridSize: gridSize);
      final center = [
        (cell % gridSize - (gridSize - 1) / 2) * 0.22,
        0.65 + (cell ~/ gridSize) * 0.22,
        0.0,
      ];
      final vertices = <double>[];
      final triangles = <GlbTriangle>[];
      final indices = <int, int>{};
      int vertex(int i) => indices.putIfAbsent(i, () {
        final index = vertices.length ~/ 3;
        for (int axis = 0; axis < 3; axis++) {
          final raw =
              source.vertices[3 * i + axis] * source.normRadius +
              source.normCenter[axis];
          vertices.add((raw - center[axis]) / (0.1 * math.sqrt(3)));
        }
        return index;
      });
      for (final face in faces) {
        if (source.stageCellForTriangle(face, gridSize: gridSize) != cell) {
          continue;
        }
        triangles.add(
          GlbTriangle(
            i0: vertex(face.i0),
            i1: vertex(face.i1),
            i2: vertex(face.i2),
            materialIndex: 0,
          ),
        );
      }
      final finish =
          !usePuzzle && material == 'ruby_gloss' && ore != OreType.ruby
          ? GlbMaterial(
              baseColor: ore.baseColor,
              metallic: 0.92,
              roughness: 0.22,
            )
          : source.materials[faces.first.materialIndex];
      return GlbMeshData(
        vertices: vertices,
        triangles: triangles,
        materials: [finish],
        materialStyle: MaterialStyle.metal,
      );
    });
  }
}

class TrophyThumbnail extends StatelessWidget {
  const TrophyThumbnail({super.key, required this.assetPath});
  final String assetPath;

  @override
  Widget build(BuildContext context) =>
      GlbMeshIcon(mesh: GlbLoader.fromAsset(assetPath), zoom: 1.55);
}

class TrophyOreIcon extends StatelessWidget {
  const TrophyOreIcon({super.key, required this.ore, this.puzzleId});
  final OreType ore;
  final String? puzzleId;

  @override
  Widget build(BuildContext context) => GlbMeshIcon(
    mesh: TrophyBlocks.forOre(ore, puzzleId: puzzleId),
    zoom: 1.45,
  );
}

class GlbMeshIcon extends StatelessWidget {
  const GlbMeshIcon({super.key, required this.mesh, required this.zoom});
  final Future<GlbMeshData> mesh;
  final double zoom;

  @override
  Widget build(BuildContext context) => FutureBuilder<GlbMeshData>(
    future: mesh,
    builder: (context, snapshot) => snapshot.hasData
        ? RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _GlbPainter(
                mesh: snapshot.requireData,
                yaw: 0.42,
                pitch: 0.32,
                zoom: zoom,
                showWireframe: false,
                shadow: false,
              ),
            ),
          )
        : const SizedBox.expand(),
  );
}

/// Reusable golden heart trophy widget using the heart_trophy GLB mesh with
/// crown_gold replacing ruby_gloss while keeping the original pedestal.
class GoldenHeart extends StatefulWidget {
  const GoldenHeart({super.key, this.autoRotate = true});

  final bool autoRotate;

  @override
  State<GoldenHeart> createState() => _GoldenHeartState();
}

class _GoldenHeartState extends State<GoldenHeart> {
  static Future<GlbMeshData>? _goldenHeartFuture;

  static Future<GlbMeshData> _loadGoldenHeart() {
    return _goldenHeartFuture ??= () async {
      final heart = await GlbLoader.fromAsset('assets/models/heart_trophy.glb');
      final crown = await GlbLoader.fromAsset('assets/models/crown_trophy.glb');
      final crownGold = crown.materials.firstWhere(
        (m) => m.name == 'crown_gold',
      );
      final materials = heart.materials
          .map((m) => m.name == 'ruby_gloss' ? crownGold : m)
          .toList(growable: false);
      return GlbMeshData(
        vertices: heart.vertices,
        triangles: heart.triangles,
        materials: materials,
        normCenter: heart.normCenter,
        normRadius: heart.normRadius,
        materialStyle: heart.materialStyle,
      );
    }();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<GlbMeshData>(
      future: _loadGoldenHeart(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        return Glb3DViewer.fromMesh(
          mesh: snapshot.data!,
          autoRotate: widget.autoRotate,
        );
      },
    );
  }
}

class Glb3DViewer extends StatefulWidget {
  const Glb3DViewer({
    super.key,
    required String this.assetPath,
    this.autoRotate = false,
    this.frontPreview = false,
    this.materialStyle,
    this.initialZoom = 1.0,
    this.showWireframe = false,
    this.onTelemetry,
  }) : mesh = null;

  const Glb3DViewer.fromMesh({
    super.key,
    required GlbMeshData this.mesh,
    this.autoRotate = false,
    this.frontPreview = false,
    this.materialStyle,
    this.initialZoom = 1.0,
    this.showWireframe = false,
    this.onTelemetry,
  }) : assetPath = null;

  final String? assetPath;
  final GlbMeshData? mesh;
  final bool autoRotate;
  final bool frontPreview;
  final MaterialStyle? materialStyle;
  final double initialZoom;
  final bool showWireframe;
  final void Function(GlbMeshData mesh)? onTelemetry;

  static const double maxZoom = 2.2;

  @override
  State<Glb3DViewer> createState() => Glb3DViewerState();
}

class Glb3DViewerState extends State<Glb3DViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  double _lastPhase = 0;
  GlbMeshData? _mesh;
  String? _error;

  Timer? _rotationDelay;
  late double _yaw = widget.frontPreview ? 0 : 0.65;
  late double _pitch = widget.frontPreview ? 0 : 0.42;
  @visibleForTesting
  (double, double) get orientation => (_yaw, _pitch);
  late double _zoom = widget.initialZoom;
  double _baseZoom = 1.0;
  Offset _pan = Offset.zero;

  @override
  void initState() {
    super.initState();
    _ticker =
        AnimationController(vsync: this, duration: const Duration(seconds: 28))
          ..addListener(() {
            if (widget.autoRotate && mounted) {
              setState(() {
                final phase = _ticker.value;
                _yaw += ((phase - _lastPhase) % 1) * 2 * math.pi;
                _lastPhase = phase;
              });
            }
          });
    if (widget.mesh != null) {
      _mesh = widget.mesh;
      _meshReady(widget.mesh!);
    } else {
      _loadAsset();
    }
  }

  @override
  void didUpdateWidget(covariant Glb3DViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mesh != null) {
      if (oldWidget.mesh != widget.mesh) {
        _mesh = widget.mesh;
        _error = null;
        _meshReady(widget.mesh!);
      }
    } else if (oldWidget.assetPath != widget.assetPath ||
        oldWidget.mesh != null) {
      _loadAsset();
    }
    if (oldWidget.autoRotate != widget.autoRotate ||
        oldWidget.frontPreview != widget.frontPreview) {
      _startRotation();
    }
  }

  // Bound the projected extents through a full upright turn, once per mesh.
  // The preview is square and its optical centre sits at 52% of the height.
  double _initialZoom(GlbMeshData mesh) {
    if (!widget.frontPreview) return widget.initialZoom;
    final vertices = mesh.vertices;
    var extent = 0.0;
    for (var i = 0; i < vertices.length; i += 3) {
      final x = vertices[i], y = vertices[i + 1], z = vertices[i + 2];
      final radius = math.sqrt(x * x + z * z);
      final ratio = radius / _GlbPainter.eyeDistance;
      extent = math.max(extent, radius / math.sqrt(1 - ratio * ratio));
      extent = math.max(extent, y.abs() / (1 - ratio));
    }
    return math.min(
      widget.initialZoom,
      .46 / (_GlbPainter.scaleFactor * extent),
    );
  }

  void _meshReady(GlbMeshData mesh) {
    _zoom = _initialZoom(mesh);
    _startRotation();
    widget.onTelemetry?.call(mesh);
  }

  void _stopRotation() {
    _rotationDelay?.cancel();
    _ticker.stop();
  }

  void _startRotation() {
    _stopRotation();
    if (!widget.autoRotate || _mesh == null) return;
    if (widget.frontPreview) {
      _rotationDelay = Timer(const Duration(seconds: 1), () {
        if (mounted) _ticker.repeat();
      });
    } else {
      _ticker.repeat();
    }
  }

  Future<void> _loadAsset() async {
    _stopRotation();
    final path = widget.assetPath;
    if (path == null) return;
    setState(() {
      _mesh = null;
      _error = null;
    });
    try {
      final GlbMeshData mesh = await GlbLoader.fromAsset(path);
      if (!mounted || path != widget.assetPath) return;
      setState(() {
        _mesh = mesh;
      });
      _meshReady(mesh);
    } catch (e) {
      if (!mounted || path != widget.assetPath) return;
      setState(() {
        _error = e.toString();
      });
    }
  }

  void resetCamera() {
    setState(() {
      _yaw = widget.frontPreview ? 0 : 0.65;
      _pitch = widget.frontPreview ? 0 : 0.42;
      _zoom = _mesh == null ? widget.initialZoom : _initialZoom(_mesh!);
      _pan = Offset.zero;
    });
  }

  void setZoom(double value) {
    setState(() {
      _zoom = value.clamp(0.65, Glb3DViewer.maxZoom);
    });
  }

  @override
  void dispose() {
    _rotationDelay?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Text(
          context.tr(
            'GLB Yükleme Hatası:\n$_error',
            'GLB loading error:\n$_error',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12),
        ),
      );
    }
    if (_mesh == null) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Color(0xFFD4AF37),
        ),
      );
    }

    return Listener(
      onPointerDown: (_) => _stopRotation(),
      child: GestureDetector(
        onScaleStart: (ScaleStartDetails details) {
          if (_ticker.isAnimating) {
            _ticker.stop();
          }
          _baseZoom = _zoom;
        },
        onScaleUpdate: (ScaleUpdateDetails details) {
          setState(() {
            if (details.pointerCount == 1) {
              final freeOrbit = widget.mesh != null;
              final limit = freeOrbit ? math.pi / 2 : 1.25;
              _yaw += details.focalPointDelta.dx * (freeOrbit ? -.013 : .012);
              _pitch = (_pitch + details.focalPointDelta.dy * .012).clamp(
                -limit,
                limit,
              );
            } else {
              _zoom = (_baseZoom * details.scale).clamp(
                0.65,
                Glb3DViewer.maxZoom,
              );
              final offset = _pan + details.focalPointDelta;
              final size = context.size!;
              _pan = Offset(
                offset.dx.clamp(-size.width * .45, size.width * .45),
                offset.dy.clamp(-size.height * .45, size.height * .45),
              );
            }
          });
        },
        child: CustomPaint(
          painter: _GlbPainter(
            mesh: _mesh!,
            hideBase: widget.mesh != null && _pitch < 0,
            materialStyle: widget.materialStyle,
            yaw: _yaw,
            pitch: _pitch,
            zoom: _zoom,
            pan: _pan,
            showWireframe: widget.showWireframe,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _ProjectedTri {
  _ProjectedTri({
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.depth,
    required this.paintOrder,
    required this.color,
    required this.style,
  });

  final double x0, y0, x1, y1, x2, y2;
  final double depth;
  final int paintOrder;
  final Color color;
  final MaterialStyle? style;
}

class _GlbPainter extends CustomPainter {
  static const eyeDistance = 3.2;
  static const scaleFactor = 0.36;
  _GlbPainter({
    this.shadow = true,
    this.hideBase = false,
    this.materialStyle,
    required this.mesh,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    this.pan = Offset.zero,
    required this.showWireframe,
  });

  final bool shadow;
  final bool hideBase;
  final MaterialStyle? materialStyle;
  final GlbMeshData mesh;
  final double yaw;
  final double pitch;
  final double zoom;
  final Offset pan;
  final bool showWireframe;

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width * 0.5 + pan.dx;
    final double cy = size.height * 0.52 + pan.dy;
    final double scale = math.min(size.width, size.height) * scaleFactor * zoom;

    // Soft studio floor shadow ellipse
    if (shadow && !hideBase) {
      final Paint shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + scale * 0.92),
          width: scale * 1.45,
          height: scale * 0.36,
        ),
        shadowPaint,
      );
    }
    final double cosY = math.cos(yaw);
    final double sinY = math.sin(yaw);
    final double cosP = math.cos(pitch);
    final double sinP = math.sin(pitch);

    final int vCount = mesh.vertexCount;
    final Float64List tx = Float64List(vCount);
    final Float64List ty = Float64List(vCount);
    final Float64List tz = Float64List(vCount);

    for (int i = 0; i < vCount; i++) {
      final double vx = mesh.vertices[i * 3];
      final double vy = mesh.vertices[i * 3 + 1];
      final double vz = mesh.vertices[i * 3 + 2];

      // Rotate around Y (yaw)
      final double x1 = vx * cosY - vz * sinY;
      final double z1 = vx * sinY + vz * cosY;
      // Rotate around X (pitch)
      final double y2 = vy * cosP - z1 * sinP;
      final double z2 = vy * sinP + z1 * cosP;

      tx[i] = x1;
      ty[i] = y2;
      tz[i] = z2;
    }

    final eyeHeight = mesh.normCenter[1] + eyeDistance * sinP * mesh.normRadius;
    final List<_ProjectedTri> projected = <_ProjectedTri>[];
    for (final GlbTriangle tri in mesh.triangles) {
      final material = mesh.materials[tri.materialIndex];
      final isBase =
          material.name == 'slate_matte' || material.name == 'gold_trim';
      if (hideBase && isBase) continue;
      final double ax = tx[tri.i0], ay = ty[tri.i0], az = tz[tri.i0];
      final double bx = tx[tri.i1], by = ty[tri.i1], bz = tz[tri.i1];
      final double cx3 = tx[tri.i2], cy3 = ty[tri.i2], cz3 = tz[tri.i2];

      final double ux = bx - ax, uy = by - ay, uz = bz - az;
      final double vx = cx3 - ax, vy = cy3 - ay, vz = cz3 - az;

      double nx = uy * vz - uz * vy;
      double ny = uz * vx - ux * vz;
      double nz = ux * vy - uy * vx;

      // Cull relative to the perspective eye, including at grazing angles.
      if (nz * (eyeDistance - az) - nx * ax - ny * ay <= 0) continue;

      final double nLen = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (nLen < 1e-6) continue;
      nx /= nLen;
      ny /= nLen;
      nz /= nLen;

      final double p0 = eyeDistance / (eyeDistance - az);
      final double p1 = eyeDistance / (eyeDistance - bz);
      final double p2 = eyeDistance / (eyeDistance - cz3);

      projected.add(
        _ProjectedTri(
          style: isBase ? null : (materialStyle ?? mesh.materialStyle),
          x0: cx + ax * scale * p0,
          y0: cy - ay * scale * p0,
          x1: cx + bx * scale * p1,
          y1: cy - by * scale * p1,
          x2: cx + cx3 * scale * p2,
          y2: cy - cy3 * scale * p2,
          depth: (az + bz + cz3) / 3.0,
          paintOrder: mesh.materials[tri.materialIndex].trophyPaintOrder(
            eyeHeight,
          ),
          color: mesh.materials[tri.materialIndex].studioColor(
            nx,
            ny,
            nz,
            materialStyle: isBase
                ? null
                : (materialStyle ?? mesh.materialStyle),
          ),
        ),
      );
    }

    // Painter's algorithm (back to front)
    projected.sort((a, b) {
      final order = a.paintOrder.compareTo(b.paintOrder);
      return order == 0 ? a.depth.compareTo(b.depth) : order;
    });

    if (projected.isNotEmpty) {
      final Paint batchPaint = Paint()..isAntiAlias = false;
      final List<Offset> batchPositions = <Offset>[];
      final List<Color> batchColors = <Color>[];

      void flushBatch() {
        if (batchPositions.isEmpty) return;
        final ui.Vertices vertices = ui.Vertices(
          ui.VertexMode.triangles,
          batchPositions,
          colors: batchColors,
        );
        canvas.drawVertices(vertices, ui.BlendMode.dst, batchPaint);
        batchPositions.clear();
        batchColors.clear();
      }

      for (final tri in projected) {
        if (tri.style == null || tri.style == MaterialStyle.metal) {
          batchPositions.add(Offset(tri.x0, tri.y0));
          batchPositions.add(Offset(tri.x1, tri.y1));
          batchPositions.add(Offset(tri.x2, tri.y2));
          batchColors.add(tri.color);
          batchColors.add(tri.color);
          batchColors.add(tri.color);
        } else {
          flushBatch();
          final path = Path()
            ..moveTo(tri.x0, tri.y0)
            ..lineTo(tri.x1, tri.y1)
            ..lineTo(tri.x2, tri.y2)
            ..close();
          paintTrophySurface(canvas, path, tri.color, tri.style);
        }
      }
      flushBatch();

      if (showWireframe) {
        final Paint wirePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.65
          ..color = Colors.white.withValues(alpha: 0.22);
        final Path wirePath = Path();
        for (final _ProjectedTri tri in projected) {
          wirePath
            ..moveTo(tri.x0, tri.y0)
            ..lineTo(tri.x1, tri.y1)
            ..lineTo(tri.x2, tri.y2)
            ..close();
        }
        canvas.drawPath(wirePath, wirePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlbPainter oldDelegate) {
    return oldDelegate.materialStyle != materialStyle ||
        oldDelegate.shadow != shadow ||
        oldDelegate.hideBase != hideBase ||
        oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.zoom != zoom ||
        oldDelegate.pan != pan ||
        oldDelegate.showWireframe != showWireframe ||
        oldDelegate.mesh != mesh;
  }
}
