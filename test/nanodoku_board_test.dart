import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/board.dart';

bool _isRegionFourConnected(int size, List<int> regions, int regionId) {
  final cells = <int>[];
  for (var i = 0; i < regions.length; i++) {
    if (regions[i] == regionId) {
      cells.add(i);
    }
  }
  if (cells.isEmpty) return false;

  final visited = <int>{cells.first};
  final queue = Queue<int>()..add(cells.first);

  while (queue.isNotEmpty) {
    final idx = queue.removeFirst();
    final r = idx ~/ size;
    final c = idx % size;

    final neighbors = <int>[
      if (r > 0) (r - 1) * size + c,
      if (r + 1 < size) (r + 1) * size + c,
      if (c > 0) r * size + (c - 1),
      if (c + 1 < size) r * size + (c + 1),
    ];

    for (final next in neighbors) {
      if (regions[next] == regionId && visited.add(next)) {
        queue.add(next);
      }
    }
  }

  return visited.length == cells.length;
}

int _countSolutionsUpToTwo(int size, List<int> regions) {
  final usedCol = List<bool>.filled(size, false);
  final usedRegion = List<bool>.filled(size, false);
  var solutions = 0;

  void backtrack(int row, int prevCol) {
    if (solutions >= 2) return;
    if (row == size) {
      solutions++;
      return;
    }

    for (var col = 0; col < size; col++) {
      if (usedCol[col]) continue;
      if (row > 0 && (col - prevCol).abs() <= 1) continue;

      final region = regions[row * size + col];
      if (usedRegion[region]) continue;

      usedCol[col] = true;
      usedRegion[region] = true;
      backtrack(row + 1, col);
      usedCol[col] = false;
      usedRegion[region] = false;

      if (solutions >= 2) return;
    }
  }

  backtrack(0, -2);
  return solutions;
}

void main() {
  test('500 distinct boards are connected and solvable by deduction alone', () {
    final maps = <String>{};
    for (var level = 1; level <= 500; level++) {
      final board = NanodokuBoard.forLevel(level);
      final repeat = NanodokuBoard.forLevel(level);
      expect(maps.add(board.regions.join()), isTrue, reason: 'level $level');
      final cats = <int>{};
      for (int step = 0; step < board.size; step++) {
        final hint = board.hint(cats);
        expect(hint, isNotNull, reason: 'level $level step $step');
        expect(board.isCat(hint!.cell), isTrue);
        expect(cats.add(hint.cell), isTrue);
      }
      expect(board.hint(cats), isNull);
      final areas = List.filled(board.size, 0);
      for (final region in board.regions) {
        areas[region]++;
      }
      expect(areas.where((count) => count > 1).length, greaterThan(1));

      expect(board.size, inInclusiveRange(5, 8), reason: 'level $level size');
      expect(
        board.regions.length,
        board.size * board.size,
        reason: 'level $level regions length',
      );
      expect(
        board.columns.length,
        board.size,
        reason: 'level $level columns length',
      );

      expect(
        repeat.size,
        board.size,
        reason: 'level $level deterministic size',
      );
      expect(
        repeat.regions,
        board.regions,
        reason: 'level $level deterministic regions',
      );
      expect(
        repeat.columns,
        board.columns,
        reason: 'level $level deterministic columns',
      );

      for (final r in board.regions) {
        expect(
          r,
          inInclusiveRange(0, board.size - 1),
          reason: 'level $level region id range',
        );
      }

      for (var regionId = 0; regionId < board.size; regionId++) {
        expect(
          _isRegionFourConnected(board.size, board.regions, regionId),
          isTrue,
          reason: 'level $level region $regionId not 4-connected',
        );
      }

      final seenCols = <int>{};
      final seenRegions = <int>{};
      for (var row = 0; row < board.size; row++) {
        final col = board.columns[row];
        expect(
          col,
          inInclusiveRange(0, board.size - 1),
          reason: 'level $level row $row column range',
        );
        expect(
          seenCols.add(col),
          isTrue,
          reason: 'level $level duplicate column $col',
        );

        final region = board.regions[row * board.size + col];
        expect(
          seenRegions.add(region),
          isTrue,
          reason: 'level $level duplicate region $region',
        );

        if (row > 0) {
          expect(
            (col - board.columns[row - 1]).abs(),
            greaterThan(1),
            reason: 'level $level row $row consecutive columns too close',
          );
        }
      }

      expect(
        _countSolutionsUpToTwo(board.size, board.regions),
        1,
        reason: 'level $level must have a unique solution',
      );
    }
  });
}
