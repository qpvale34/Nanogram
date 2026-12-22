import 'dart:math';

/// A puzzle is accepted only when forced moves solve it without guessing.
class NanodokuBoard {
  NanodokuBoard._(this.columns, this.regions);

  final List<int> columns;
  final List<int> regions;
  int get size => columns.length;

  factory NanodokuBoard.forLevel(int level) {
    if (level < 1) throw ArgumentError.value(level, 'level');
    final n = level <= 6
        ? 5
        : level <= 18
        ? 6
        : level <= 36
        ? 7
        : 8;
    final random = Random(level);
    final cols = List.generate(n, (i) => i);
    // Seed one cat per row in distinct, non-touching columns.
    bool place(int row) {
      if (row == n) return true;
      final choices = cols.sublist(row)..shuffle(random);
      for (final col in choices) {
        if (row > 0 && (cols[row - 1] - col).abs() <= 1) continue;
        final pos = cols.indexOf(col);
        cols[pos] = cols[row];
        cols[row] = col;
        if (place(row + 1)) return true;
        cols[row] = cols[pos];
        cols[pos] = col;
      }
      return false;
    }

    if (!place(0)) throw StateError('No placement for $n');
    final seeds = [for (int r = 0; r < n; r++) r * n + cols[r]];
    final neighbors = List.generate(
      n * n,
      (i) => [
        if (i >= n) i - n,
        if (i < n * n - n) i + n,
        if (i % n > 0) i - 1,
        if (i % n < n - 1) i + 1,
      ],
    );
    // Keep one single-cell region as a starting clue. Grow the others
    // along shared edges, so each color always forms one territory.
    for (var attempt = 0; attempt < 96; attempt++) {
      final map = List.filled(n * n, -1);
      final start = random.nextInt(n);
      final frontier = <(int, int)>[];
      void claim(int i, int color) {
        map[i] = color;
        if (color != start) {
          for (final j in neighbors[i]) {
            if (map[j] == -1) frontier.add((j, color));
          }
        }
      }

      for (var r = 0; r < n; r++) {
        claim(seeds[r], r);
      }
      while (frontier.isNotEmpty) {
        final k = random.nextInt(frontier.length);
        final (i, color) = frontier[k];
        frontier[k] = frontier.last;
        frontier.removeLast();
        if (map[i] == -1) claim(i, color);
      }
      final board = NanodokuBoard._(cols, map);
      final found = <int>{};
      while (found.length < n) {
        final hint = board.hint(found);
        if (hint == null) break;
        found.add(hint.cell);
      }
      if (found.length == n) return board;
    }
    // Bounded fallback. Isolated, non-touching seeds cannot disconnect
    // the remaining background. All but one cat are forced immediately.
    final map = List.filled(n * n, 0);
    for (int r = 1; r < n; r++) {
      map[seeds[r]] = r;
    }
    return NanodokuBoard._(cols, map);
  }

  bool isCat(int i) =>
      i >= 0 && i < regions.length && columns[i ~/ size] == i % size;

  bool excludes(int i, int cat) =>
      i ~/ size == cat ~/ size ||
      i % size == cat % size ||
      regions[i] == regions[cat] ||
      ((i ~/ size - cat ~/ size).abs() == 1 &&
          (i % size - cat % size).abs() == 1);

  /// Ignore pencil marks. A mistaken X must never produce a false hint.
  ({int cell, int group})? hint(Set<int> cats) {
    final counts = List.filled(3 * size, 0);
    final last = List.filled(3 * size, -1);
    for (var i = 0; i < regions.length; i++) {
      if (cats.any((cat) => excludes(i, cat))) continue;
      for (final group in [regions[i], size + i ~/ size, 2 * size + i % size]) {
        counts[group]++;
        last[group] = i;
      }
    }
    final group = counts.indexOf(1);
    return group < 0 ? null : (cell: last[group], group: group ~/ size);
  }
}
