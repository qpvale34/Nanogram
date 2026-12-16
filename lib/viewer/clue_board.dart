import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';

class _Lines {
  _Lines(NonogramPuzzle p)
    : rows = [for (int i = 0; i < p.height; i++) p.rowCluesForLayer(i).single],
      columns = p.colClues;
  final List<List<OreClue>> rows, columns;
  late final int left = rows.map((e) => e.length).reduce(math.max);
  late final int top = columns.map((e) => e.length).reduce(math.max);
}

/// The renderer and the hit tester share one projection. The two clue
/// strips stay pinned to the visible grid even when a board is enlarged.
class ClueLayout {
  static final _cache = Expando<_Lines>();
  ClueLayout(Size size, this.puzzle, double zoom, Offset requested)
    : _lines = _cache[puzzle] ??= _Lines(puzzle) {
    final w = math.max(1.0, size.width - 12);
    final h = math.max(1.0, size.height - 52);
    final n = puzzle.size;
    final base = math.min(
      24.0,
      math.min(w / (n + _lines.left), h / (n + _lines.top + 2)),
    );
    // Enlarge small digits on late boards without crowding out the cells.
    final cap = math.min(
      24.0,
      math.min(w * .55 / _lines.left, h * .55 / _lines.top),
    );
    step = math.max(base, math.min(base * zoom, cap));
    final left = step * _lines.left;
    final top = step * _lines.top;
    final fit = math.min(
      (w - base * _lines.left) / n,
      (h - base * _lines.top) / (n + 1.8),
    );
    tile = fit * zoom;
    final side = tile * n;
    final width = math.min(w - left, side);
    final height = math.min(h - top, side);
    window = Rect.fromLTWH(
      (size.width - width + left) / 2,
      44 +
          (h - height + top) / 2 -
          math.min(fit * .8, (h - height - top).abs() / 2),
      width,
      height,
    );
    final dx = (side - width) / 2, dy = (side - height) / 2;
    pan = Offset(requested.dx.clamp(-dx, dx), requested.dy.clamp(-dy, dy));
  }
  final NonogramPuzzle puzzle;
  final _Lines _lines;
  late final Rect window;
  late final Offset pan;
  late final double step, tile;
  Offset get center => window.center + pan;
  Offset get origin => center - Offset(tile, tile) * (puzzle.size / 2);
}

class CluePainter extends CustomPainter {
  CluePainter(this.layout, this.placed);
  final ClueLayout layout;
  final List<List<OreType?>> placed;

  @override
  void paint(Canvas canvas, Size size) {
    final l = layout,
        n = l.puzzle.size,
        grid = l.window,
        s = l.step,
        t = l.tile;
    final pen = Paint();
    final labels = <(int, bool), TextPainter>{};
    void badge(OreClue clue, Offset point, bool done) {
      final color = clue.ore?.baseColor ?? const Color(0xff344960);
      final dark = color.computeLuminance() > .31;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: point, width: s * .93, height: s * .93),
        Radius.circular(s * .2),
      );
      canvas.drawRRect(
        rect,
        pen
          ..style = PaintingStyle.fill
          ..color = color.withValues(alpha: done ? 0.38 : 1.0),
      );
      canvas.drawRRect(
        rect,
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .65
          ..color = done ? const Color(0xff38b3bb) : const Color(0x99dbfbff),
      );
      final label = labels.putIfAbsent(
        (clue.count, dark && !done),
        () => TextPainter(
          text: TextSpan(
            text: clue.count.toString(),
            style: TextStyle(
              height: 1,
              color: dark && !done ? const Color(0xff071427) : Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: s * (clue.count > 9 ? 0.64 : 0.79),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
      );
      label.paint(canvas, point - Offset(label.width, label.height) / 2);
      if (done) {
        canvas.drawLine(
          point - Offset(s * .39, 0),
          point + Offset(s * .39, 0),
          pen
            ..color = const Color(0xff6af7ed)
            ..strokeWidth = 1.3,
        );
      }
    }

    for (final vertical in [false, true]) {
      canvas.save();
      canvas.clipRect(
        vertical
            ? Rect.fromLTRB(grid.left, 0, grid.right, grid.top)
            : Rect.fromLTRB(0, grid.top, grid.left, grid.bottom),
      );
      for (int i = 0; i < n; i++) {
        final axis = vertical ? i : n - 1 - i;
        final line = vertical ? l._lines.columns[axis] : l._lines.rows[axis];
        final done =
            line.fold<int>(0, (v, c) => v + c.count) ==
            (vertical ? placed.map((row) => row[axis]) : placed[axis])
                .where((o) => o != null && o != crossMark)
                .length;
        for (int j = 0; j < line.length; j++) {
          final d = (line.length - j - .5) * s;
          badge(
            line[j],
            vertical
                ? Offset(l.origin.dx + (i + .5) * t, grid.top - d)
                : Offset(grid.left - d, l.origin.dy + (i + .5) * t),
            done,
          );
        }
      }
      canvas.restore();
    }
    for (final label in labels.values) {
      label.dispose();
    }
    canvas.save();
    canvas.clipRect(grid);
    pen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = l.puzzle.stage == 1
          ? const Color(0x88516472)
          : const Color(0x8876c5d8);
    for (int i = 5; i < n; i += 5) {
      final pos = l.origin + Offset(t * i, t * i);
      canvas.drawLine(
        Offset(pos.dx, grid.top),
        Offset(pos.dx, grid.bottom),
        pen,
      );
      canvas.drawLine(
        Offset(grid.left, pos.dy),
        Offset(grid.right, pos.dy),
        pen,
      );
    }
    pen
      ..strokeWidth = math.max(1.5, t * .085)
      ..strokeCap = StrokeCap.round
      ..color = l.puzzle.stage == 1
          ? const Color(0xff526674)
          : const Color(0xffb9efff);
    for (int y = 0; y < n; y++) {
      for (int x = 0; x < n; x++) {
        if (placed[y][x] != crossMark) continue;
        final mid = l.origin + Offset(x + .5, n - y - .5) * t;
        for (final d in [Offset(.22, .22) * t, Offset(-.22, .22) * t]) {
          canvas.drawLine(mid - d, mid + d, pen);
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CluePainter old) =>
      old.placed != placed ||
      old.layout.puzzle != layout.puzzle ||
      old.layout.tile != layout.tile ||
      old.layout.center != layout.center ||
      old.layout.window != layout.window;
}
