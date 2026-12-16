import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';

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
  test('eleven stages contain three unique models each', () {
    expect(blueprints.length, 33);
    final ids = blueprints.map((b) => b.id).toSet();
    expect(ids.length, 33);
    for (final bp in blueprints) {
      expect(bp.id.isNotEmpty, isTrue);
      expect(bp.title.isNotEmpty, isTrue);
    }
  });

  test('advanced stages add ores, shapes and progressively larger builds', () {
    final original = blueprints.take(9);
    var previous = original.map((b) => b.cells.length).reduce(math.max);
    final maxTools = original
        .map((b) => b.cells.values.map((p) => p.tool).toSet().length)
        .reduce(math.max);
    for (final b in blueprints.skip(9)) {
      expect(b.cells.length, greaterThan(previous), reason: b.title);
      previous = b.cells.length;
      expect(
        b.cells.values.map((p) => p.tool).toSet().length,
        greaterThan(maxTools),
        reason: b.title,
      );
    }
    for (final start in [9, 12]) {
      final pieces = blueprints
          .skip(start)
          .take(3)
          .expand((b) => b.cells.values);
      expect(
        pieces.map((p) => p.$1),
        containsAll([
          OreType.copper,
          OreType.jade,
          if (start == 12) ...[OreType.silver, OreType.garnet],
        ]),
      );
      expect(
        pieces.map((p) => p.$2),
        containsAll([
          BlockShape.hexagon,
          BlockShape.crystal,
          BlockShape.column,
          BlockShape.dome,
        ]),
      );
    }
  });

  test('each blueprint satisfies bounds, floor, count, and depth', () {
    for (final bp in blueprints) {
      final cells = bp.cells;
      expect(
        cells.length,
        inInclusiveRange(
          65,
          blueprints.indexOf(bp) < 9
              ? 300
              : blueprints.indexOf(bp) < 15
              ? 600
              : 825,
        ),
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

      final limit = blueprints.indexOf(bp) < 12
          ? 9
          : blueprints.indexOf(bp) < 15
          ? 11
          : 15;
      expect(width, lessThanOrEqualTo(limit), reason: '${bp.id} width=$width');
      expect(depth, lessThanOrEqualTo(limit), reason: '${bp.id} depth=$depth');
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
