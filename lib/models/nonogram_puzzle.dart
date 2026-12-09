import 'package:flutter/material.dart';

enum OreType { ruby, gold, emerald, diamond, obsidian }

extension OreTypeMeta on OreType {
  String get label {
    switch (this) {
      case OreType.ruby:
        return 'Yakut';
      case OreType.gold:
        return 'Altın';
      case OreType.emerald:
        return 'Zümrüt';
      case OreType.diamond:
        return 'Elmas';
      case OreType.obsidian:
        return 'Obsidyen';
    }
  }

  String get shortLabel {
    switch (this) {
      case OreType.ruby:
        return 'Yakut';
      case OreType.gold:
        return 'Altın';
      case OreType.emerald:
        return 'Zümrüt';
      case OreType.diamond:
        return 'Elmas';
      case OreType.obsidian:
        return 'Obsid.';
    }
  }

  Color get baseColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFFE11D48);
      case OreType.gold:
        return const Color(0xFFF59E0B);
      case OreType.emerald:
        return const Color(0xFF10B981);
      case OreType.diamond:
        return const Color(0xFF06B6D4);
      case OreType.obsidian:
        return const Color(0xFF4C1D95);
    }
  }

  Color get topColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFFFB7185);
      case OreType.gold:
        return const Color(0xFFFCD34D);
      case OreType.emerald:
        return const Color(0xFF34D399);
      case OreType.diamond:
        return const Color(0xFF67E8F9);
      case OreType.obsidian:
        return const Color(0xFF7C3AED);
    }
  }

  Color get sideColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFF9F1239);
      case OreType.gold:
        return const Color(0xFFB45309);
      case OreType.emerald:
        return const Color(0xFF047857);
      case OreType.diamond:
        return const Color(0xFF0E7490);
      case OreType.obsidian:
        return const Color(0xFF2E1065);
    }
  }

  Color get darkColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFF4C0519);
      case OreType.gold:
        return const Color(0xFF78350F);
      case OreType.emerald:
        return const Color(0xFF064E3B);
      case OreType.diamond:
        return const Color(0xFF164E63);
      case OreType.obsidian:
        return const Color(0xFF1A0B3B);
    }
  }

  Color get veinColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFFFFE4E6);
      case OreType.gold:
        return const Color(0xFFFEF3C7);
      case OreType.emerald:
        return const Color(0xFFD1FAE5);
      case OreType.diamond:
        return const Color(0xFFCFFAFE);
      case OreType.obsidian:
        return const Color(0xFFC4B5FD);
    }
  }

  Color get specularColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFFFFFFFF);
      case OreType.gold:
        return const Color(0xFFFFFBEB);
      case OreType.emerald:
        return const Color(0xFFECFDF5);
      case OreType.diamond:
        return const Color(0xFFECFEFF);
      case OreType.obsidian:
        return const Color(0xFFEDE9FE);
    }
  }

  int get seed {
    switch (this) {
      case OreType.ruby:
        return 101;
      case OreType.gold:
        return 202;
      case OreType.emerald:
        return 303;
      case OreType.diamond:
        return 404;
      case OreType.obsidian:
        return 505;
    }
  }
}

class OreClue {
  const OreClue({required this.count, required this.ore});

  final int count;
  final OreType? ore;
}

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
  final List<List<OreType?>> solution;

  int get size => solution.length;

  List<List<OreClue>> get rowClues {
    return solution.map(_computeLineClues).toList();
  }

  List<List<OreClue>> get colClues {
    final List<List<OreClue>> cols = <List<OreClue>>[];
    for (int c = 0; c < size; c++) {
      final List<OreType?> col = <OreType?>[];
      for (int r = 0; r < size; r++) {
        col.add(solution[r][c]);
      }
      cols.add(_computeLineClues(col));
    }
    return cols;
  }

  int get totalTargetCells {
    int count = 0;
    for (final List<OreType?> row in solution) {
      for (final OreType? cell in row) {
        if (cell != null) count++;
      }
    }
    return count;
  }

  Map<OreType, int> get requiredOreCounts {
    final Map<OreType, int> counts = <OreType, int>{};
    for (final List<OreType?> row in solution) {
      for (final OreType? cell in row) {
        if (cell != null) {
          counts[cell] = (counts[cell] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  OreType get primaryOre {
    final Map<OreType, int> counts = requiredOreCounts;
    OreType best = OreType.ruby;
    int bestCount = -1;
    for (final MapEntry<OreType, int> entry in counts.entries) {
      if (entry.value > bestCount) {
        best = entry.key;
        bestCount = entry.value;
      }
    }
    return best;
  }

  bool isRowSatisfied(int r, List<List<OreType?>> placed) {
    final List<OreClue> target = _computeLineClues(solution[r]);
    final List<OreClue> current = _computeLineClues(placed[r]);
    return _cluesEqual(target, current);
  }

  bool isColSatisfied(int c, List<List<OreType?>> placed) {
    final List<OreType?> targetCol = <OreType?>[];
    final List<OreType?> currentCol = <OreType?>[];
    for (int r = 0; r < size; r++) {
      targetCol.add(solution[r][c]);
      currentCol.add(placed[r][c]);
    }
    return _cluesEqual(
      _computeLineClues(targetCol),
      _computeLineClues(currentCol),
    );
  }

  static bool _cluesEqual(List<OreClue> a, List<OreClue> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].count != b[i].count || a[i].ore != b[i].ore) return false;
    }
    return true;
  }

  static List<OreClue> _computeLineClues(List<OreType?> line) {
    final List<OreClue> clues = <OreClue>[];
    OreType? currentOre;
    int run = 0;
    for (final OreType? cell in line) {
      if (cell == null) {
        if (run > 0) {
          clues.add(OreClue(count: run, ore: currentOre));
          run = 0;
          currentOre = null;
        }
      } else if (cell == currentOre) {
        run++;
      } else {
        if (run > 0) {
          clues.add(OreClue(count: run, ore: currentOre));
        }
        currentOre = cell;
        run = 1;
      }
    }
    if (run > 0) {
      clues.add(OreClue(count: run, ore: currentOre));
    }
    if (clues.isEmpty) {
      clues.add(const OreClue(count: 0, ore: null));
    }
    return clues;
  }
}

const List<NonogramPuzzle> kBuiltInPuzzles = <NonogramPuzzle>[
  NonogramPuzzle(
    id: 'heart',
    title: 'Yakut Kalp',
    subtitle: '5×5 • Yakut & Altın',
    gemLabel: 'Yakut Taşlı Kupa',
    accentColor: Color(0xFFE11D48),
    glbAssetPath: 'assets/models/heart_trophy.glb',
    pngAssetPath: 'assets/models/heart_trophy.png',
    solution: <List<OreType?>>[
      <OreType?>[null, OreType.gold, null, OreType.gold, null],
      <OreType?>[
        OreType.gold,
        OreType.ruby,
        OreType.ruby,
        OreType.ruby,
        OreType.gold,
      ],
      <OreType?>[
        OreType.ruby,
        OreType.ruby,
        OreType.ruby,
        OreType.ruby,
        OreType.ruby,
      ],
      <OreType?>[null, OreType.ruby, OreType.gold, OreType.ruby, null],
      <OreType?>[null, null, OreType.ruby, null, null],
    ],
  ),
  NonogramPuzzle(
    id: 'crown',
    title: 'Altın Taç',
    subtitle: '5×5 • Altın, Yakut, Elmas & Obsidyen',
    gemLabel: 'Altın & Safir Kupa',
    accentColor: Color(0xFFF59E0B),
    glbAssetPath: 'assets/models/crown_trophy.glb',
    pngAssetPath: 'assets/models/crown_trophy.png',
    solution: <List<OreType?>>[
      <OreType?>[OreType.gold, null, OreType.ruby, null, OreType.gold],
      <OreType?>[
        OreType.gold,
        OreType.gold,
        OreType.gold,
        OreType.gold,
        OreType.gold,
      ],
      <OreType?>[
        OreType.gold,
        OreType.diamond,
        OreType.ruby,
        OreType.diamond,
        OreType.gold,
      ],
      <OreType?>[null, OreType.gold, OreType.gold, OreType.gold, null],
      <OreType?>[
        null,
        OreType.obsidian,
        OreType.obsidian,
        OreType.obsidian,
        null,
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'crystal',
    title: 'Zümrüt Elmas',
    subtitle: '5×5 • Zümrüt, Elmas & Obsidyen',
    gemLabel: 'Zümrüt Kristal Kupa',
    accentColor: Color(0xFF10B981),
    glbAssetPath: 'assets/models/crystal_trophy.glb',
    pngAssetPath: 'assets/models/crystal_trophy.png',
    solution: <List<OreType?>>[
      <OreType?>[null, null, OreType.diamond, null, null],
      <OreType?>[null, OreType.diamond, OreType.emerald, OreType.emerald, null],
      <OreType?>[
        OreType.emerald,
        OreType.emerald,
        OreType.diamond,
        OreType.emerald,
        OreType.emerald,
      ],
      <OreType?>[
        null,
        OreType.emerald,
        OreType.emerald,
        OreType.obsidian,
        null,
      ],
      <OreType?>[null, null, OreType.obsidian, null, null],
    ],
  ),
];
