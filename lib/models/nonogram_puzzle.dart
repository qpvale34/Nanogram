import 'package:flutter/material.dart';

enum CellState { empty, filled, markedX }

class NonogramPuzzle {
  const NonogramPuzzle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.gemLabel,
    required this.accentColor,
    required this.glbAssetPath,
    required this.pngAssetPath,
    required this.solution,
  });

  final String id;
  final String title;
  final String subtitle;
  final String gemLabel;
  final Color accentColor;
  final String glbAssetPath;
  final String pngAssetPath;
  final List<List<int>> solution;

  int get size => solution.length;

  List<List<int>> get rowClues {
    return solution.map(_computeLineClues).toList();
  }

  List<List<int>> get colClues {
    final List<List<int>> cols = <List<int>>[];
    for (int c = 0; c < size; c++) {
      final List<int> col = <int>[];
      for (int r = 0; r < size; r++) {
        col.add(solution[r][c]);
      }
      cols.add(_computeLineClues(col));
    }
    return cols;
  }

  int get totalTargetCells {
    int count = 0;
    for (final List<int> row in solution) {
      for (final int cell in row) {
        if (cell == 1) count++;
      }
    }
    return count;
  }

  static List<int> _computeLineClues(List<int> line) {
    final List<int> clues = <int>[];
    int run = 0;
    for (final int v in line) {
      if (v == 1) {
        run++;
      } else if (run > 0) {
        clues.add(run);
        run = 0;
      }
    }
    if (run > 0) clues.add(run);
    if (clues.isEmpty) clues.add(0);
    return clues;
  }

  static bool isLineSatisfied(List<int> targetLine, List<CellState> userLine) {
    final List<int> userBinary = userLine
        .map((CellState s) => s == CellState.filled ? 1 : 0)
        .toList();
    final List<int> targetClues = _computeLineClues(targetLine);
    final List<int> userClues = _computeLineClues(userBinary);
    if (targetClues.length != userClues.length) return false;
    for (int i = 0; i < targetClues.length; i++) {
      if (targetClues[i] != userClues[i]) return false;
    }
    return true;
  }
}

const List<NonogramPuzzle> kBuiltInPuzzles = <NonogramPuzzle>[
  NonogramPuzzle(
    id: 'heart',
    title: 'Yakut Kalp',
    subtitle: '5x5 • Başlangıç Ödülü',
    gemLabel: 'Yakut Taşlı Kupa',
    accentColor: Color(0xFFE0245E),
    glbAssetPath: 'assets/models/heart_trophy.glb',
    pngAssetPath: 'assets/models/heart_trophy.png',
    solution: <List<int>>[
      <int>[0, 1, 0, 1, 0],
      <int>[1, 1, 1, 1, 1],
      <int>[1, 1, 1, 1, 1],
      <int>[0, 1, 1, 1, 0],
      <int>[0, 0, 1, 0, 0],
    ],
  ),
  NonogramPuzzle(
    id: 'crown',
    title: 'Altın Taç',
    subtitle: '5x5 • Kraliyet Ödülü',
    gemLabel: 'Altın & Safir Kupa',
    accentColor: Color(0xFFD4AF37),
    glbAssetPath: 'assets/models/crown_trophy.glb',
    pngAssetPath: 'assets/models/crown_trophy.png',
    solution: <List<int>>[
      <int>[1, 0, 1, 0, 1],
      <int>[1, 1, 1, 1, 1],
      <int>[1, 1, 1, 1, 1],
      <int>[1, 1, 1, 1, 1],
      <int>[0, 1, 1, 1, 0],
    ],
  ),
  NonogramPuzzle(
    id: 'crystal',
    title: 'Zümrüt Elmas',
    subtitle: '5x5 • Nadir Ödül',
    gemLabel: 'Zümrüt Kristal Kupa',
    accentColor: Color(0xFF17BF63),
    glbAssetPath: 'assets/models/crystal_trophy.glb',
    pngAssetPath: 'assets/models/crystal_trophy.png',
    solution: <List<int>>[
      <int>[0, 0, 1, 0, 0],
      <int>[0, 1, 1, 1, 0],
      <int>[1, 1, 1, 1, 1],
      <int>[0, 1, 1, 1, 0],
      <int>[0, 0, 1, 0, 0],
    ],
  ),
];
