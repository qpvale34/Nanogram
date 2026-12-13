import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';

bool _isReachable(Cell cell, Set<Cell> allCells) {
  final (x, y, z) = cell;
  var blockedPosX = false;
  var blockedNegX = false;
  var blockedPosY = false;
  var blockedNegY = false;
  var blockedPosZ = false;
  var blockedNegZ = false;

  for (final (ox, oy, oz) in allCells) {
    if (oy == y && oz == z) {
      if (ox > x) blockedPosX = true;
      if (ox < x) blockedNegX = true;
    }
    if (ox == x && oz == z) {
      if (oy > y) blockedPosY = true;
      if (oy < y) blockedNegY = true;
    }
    if (ox == x && oy == y) {
      if (oz > z) blockedPosZ = true;
      if (oz < z) blockedNegZ = true;
    }
  }

  return !blockedPosX ||
      !blockedNegX ||
      !blockedPosY ||
      !blockedNegY ||
      !blockedPosZ ||
      !blockedNegZ;
}

void main() {
  test('blueprints contains 5 unique models', () {
    expect(blueprints.length, 5);
    final ids = blueprints.map((b) => b.id).toSet();
    expect(ids.length, 5);
    for (final bp in blueprints) {
      expect(bp.id.isNotEmpty, isTrue);
      expect(bp.title.isNotEmpty, isTrue);
    }
  });

  test('each blueprint satisfies bounds, floor, count, and depth', () {
    for (final bp in blueprints) {
      final cells = bp.cells;
      expect(
        cells.length,
        inInclusiveRange(65, 230),
        reason: '${bp.id} has ${cells.length} cells',
      );
      expect(
        cells.containsKey((0, 0, 0)),
        isTrue,
        reason: '${bp.id} must have a floor cell at (0, 0, 0)',
      );

      var minX = 999, maxX = -999;
      var minY = 999, maxY = -999;
      var minZ = 999, maxZ = -999;

      for (final (x, y, z) in cells.keys) {
        expect(y, greaterThanOrEqualTo(0), reason: '${bp.id} has y < 0');
        minX = math.min(minX, x);
        maxX = math.max(maxX, x);
        minY = math.min(minY, y);
        maxY = math.max(maxY, y);
        minZ = math.min(minZ, z);
        maxZ = math.max(maxZ, z);
      }

      final width = maxX - minX + 1;
      final height = maxY - minY + 1;
      final depth = maxZ - minZ + 1;

      expect(width, lessThanOrEqualTo(9), reason: '${bp.id} width=$width');
      expect(depth, lessThanOrEqualTo(9), reason: '${bp.id} depth=$depth');
      expect(width, greaterThanOrEqualTo(3), reason: '${bp.id} width=$width');
      expect(depth, greaterThanOrEqualTo(3), reason: '${bp.id} depth=$depth');
      expect(
        height,
        greaterThanOrEqualTo(4),
        reason: '${bp.id} height=$height',
      );
      expect((minX + maxX).abs(), lessThanOrEqualTo(1));
      expect((minZ + maxZ).abs(), lessThanOrEqualTo(1));
    }
  });

  test('all cells in every blueprint are orthographically reachable', () {
    for (final bp in blueprints) {
      final keySet = bp.cells.keys.toSet();
      for (final cell in keySet) {
        expect(
          _isReachable(cell, keySet),
          isTrue,
          reason: '${bp.id} has unreachable cell $cell',
        );
      }
    }
  });

  test('all BlockShape values are covered and yaw is valid', () {
    final usedShapes = <BlockShape>{};
    for (final bp in blueprints) {
      final bpShapes = <BlockShape>{};
      for (final piece in bp.cells.values) {
        final (_, shape, yaw) = piece;
        expect(
          yaw,
          inInclusiveRange(0, 3),
          reason: '${bp.id} invalid yaw $yaw',
        );
        bpShapes.add(shape);
        usedShapes.add(shape);
      }
      expect(bpShapes.contains(BlockShape.cube), isTrue);
      expect(bpShapes.length, greaterThanOrEqualTo(3));
    }
    expect(usedShapes, equals(BlockShape.values.toSet()));
  });
}
