import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/models/puzzle_checkpoint.dart';
import 'package:reklam_getirisi_uygulamasi/services/game_data_reset.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Bit zero denotes a space. All other bits represent ore colors.
int _bit(OreType? ore) => ore == null ? 1 : 2 << ore.index;

// Collect every legal line placement given only its clues and the deductions
// from intersecting lines. Equal colors require a gap, different colors do not.
List<int> _deduce(List<int> line, List<OreClue> clues) {
  final runs = clues.where((c) => c.count > 0).toList();
  final possible = List.filled(line.length, 0);
  final memo = <(int, int), bool>{};
  bool visit(int pos, int run) {
    if (pos == line.length) return run == runs.length;
    final seen = memo[(pos, run)];
    if (seen != null) return seen;
    bool valid = false;
    if (line[pos].isOdd && visit(pos + 1, run)) {
      possible[pos] |= 1;
      valid = true;
    }
    if (run < runs.length) {
      final ore = runs[run].ore;
      final mask = _bit(ore);
      final end = pos + runs[run].count;
      final gap = run + 1 < runs.length && runs[run + 1].ore == ore;
      if (end <= line.length &&
          (!gap || end < line.length && line[end].isOdd) &&
          line.getRange(pos, end).every((v) => (v & mask) != 0) &&
          visit(end + (gap ? 1 : 0), run + 1)) {
        for (int i = pos; i < end; i++) {
          possible[i] |= mask;
        }
        if (gap) {
          possible[end] |= 1;
        }
        valid = true;
      }
    }
    return memo[(pos, run)] = valid;
  }

  expect(visit(0, 0), isTrue);
  return possible;
}

void main() {
  test(
    'All 11 stages can be deduced from row and column clues without guessing',
    () {
      expect(classicPuzzles, hasLength(33));
      for (final (index, p) in classicPuzzles.indexed) {
        expect(p.stage, index ~/ 3 + 1);
        expect(p.level, index % 3 + 1);
        expect(
          p.requiredOreCounts.keys,
          p.stage == 1 ? equals([OreType.obsidian]) : hasLength(greaterThan(1)),
        );
        expect(p.requiredOreCounts.containsKey(crossMark), isFalse);
        final n = p.size;
        final cells = List.generate(
          n,
          (_) => List.filled(n, (1 << (nanogramOres.length + 1)) - 1),
        );
        for (final (y, x) in p.initialCrosses) {
          cells[y][x] = 1;
        }
        final columns = p.colClues;
        bool changed;
        do {
          changed = false;
          for (final vertical in [false, true]) {
            for (int i = 0; i < n; i++) {
              final xy = [
                for (int j = 0; j < n; j++) vertical ? (n - 1 - j, i) : (i, j),
              ];
              final masks = _deduce([
                for (final (y, x) in xy) cells[y][x],
              ], vertical ? columns[i] : p.rowCluesForLayer(i).single);
              for (int j = 0; j < n; j++) {
                final (y, x) = xy[j];
                if (cells[y][x] != masks[j]) {
                  cells[y][x] = masks[j];
                  changed = true;
                }
              }
            }
          }
        } while (changed);
        expect(cells, [
          for (final row in p.layers) row.single.map(_bit).toList(),
        ], reason: p.id);
      }
    },
  );

  test('X marks survive resume, cannot cover ore, and never earn points', () {
    final puzzle = classicPuzzles.first;
    final data = List.generate(5, (_) => List<OreType?>.filled(5, null));
    String encode() => PuzzleCheckpoint(
      puzzleId: puzzle.id,
      placed: data,
      seconds: 3,
      errors: 0,
      correct: 0,
      hints: 0,
    ).encode();
    data[0][0] = crossMark;
    final saved = PuzzleCheckpoint.tryDecode(encode(), puzzle)!;
    expect(saved.correct, 0);
    expect(saved.placed[0][0], crossMark);
    expect(PuzzleCheckpoint.tryDecode(encode(), kBuiltInPuzzles.first), isNull);
    data[0][2] = crossMark;
    expect(PuzzleCheckpoint.tryDecode(encode(), puzzle), isNull);
  });

  test('Resetting Nanogram preserves Dihegram and Hekzagram saves', () async {
    SharedPreferences.setMockInitialValues({
      'classic_record:ADA:heart': 10,
      'record:ADA:heart': 12,
      'hex_record:ADA:house': 14,
      'classic_nanogram_run:ADA': 'mark',
      'nanogram_run:ADA': 'block',
    });
    await GameDataReset.clear(hex: false, classic: true);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {
      'record:ADA:heart',
      'hex_record:ADA:house',
      'nanogram_run:ADA',
    });
  });
}
