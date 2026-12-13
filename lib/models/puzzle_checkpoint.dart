import 'dart:convert';

import 'nonogram_puzzle.dart';

class PuzzleCheckpoint {
  const PuzzleCheckpoint({
    required this.puzzleId,
    required this.placed,
    required this.selectedOre,
    required this.seconds,
    required this.errors,
    required this.correct,
    required this.hints,
  });

  final String puzzleId;
  final List<List<OreType?>> placed;
  final OreType selectedOre;
  final int seconds;
  final int errors;
  final int correct;
  final int hints;

  String encode() {
    return jsonEncode(<String, dynamic>{
      'puzzleId': puzzleId,
      'placed': <List<String?>>[
        for (final row in placed) <String?>[for (final ore in row) ore?.name],
      ],
      'selectedOre': selectedOre.name,
      'seconds': seconds,
      'errors': errors,
      'correct': correct,
      'hints': hints,
    });
  }

  static PuzzleCheckpoint? tryDecode(String? raw, NonogramPuzzle puzzle) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['puzzleId'] != puzzle.id) return null;

      final dynamic rawPlaced = decoded['placed'];
      if (rawPlaced is! List || rawPlaced.length != puzzle.height) {
        return null;
      }

      final List<List<OreType?>> placed = <List<OreType?>>[];
      int placedCount = 0;
      for (int r = 0; r < puzzle.height; r++) {
        final dynamic rawRow = rawPlaced[r];
        if (rawRow is! List || rawRow.length != puzzle.size) return null;
        final List<OreType?> row = <OreType?>[];
        for (int c = 0; c < puzzle.size; c++) {
          final dynamic cell = rawRow[c];
          if (cell == null) {
            row.add(null);
          } else if (cell is String) {
            final OreType? ore = _oreByName(cell);
            final OreType? expected = puzzle.layers[r].single[c];
            if (ore == null || ore != expected) return null;
            row.add(ore);
            placedCount++;
          } else {
            return null;
          }
        }
        placed.add(row);
      }

      if (placedCount >= puzzle.totalTargetCells) return null;

      final OreType selectedOre =
          _oreByName(
            decoded['selectedOre'] is String
                ? decoded['selectedOre'] as String
                : null,
          ) ??
          puzzle.primaryOre;
      final int seconds = _nonNegativeInt(decoded['seconds']) ?? 0;
      final int errors = _nonNegativeInt(decoded['errors']) ?? 0;
      final int correct = placedCount;
      final int hints = _nonNegativeInt(decoded['hints']) ?? 0;

      return PuzzleCheckpoint(
        puzzleId: puzzle.id,
        placed: placed,
        selectedOre: selectedOre,
        seconds: seconds,
        errors: errors,
        correct: correct,
        hints: hints,
      );
    } on FormatException {
      return null;
    }
  }

  static String? extractPuzzleId(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final dynamic id = decoded['puzzleId'];
        return id is String ? id : null;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static OreType? _oreByName(String? name) {
    if (name == null) return null;
    for (final ore in OreType.values) {
      if (ore.name == name) return ore;
    }
    return null;
  }

  static int? _nonNegativeInt(dynamic value) {
    if (value is int && value >= 0) return value;
    return null;
  }
}
