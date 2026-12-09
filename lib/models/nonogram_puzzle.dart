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
    required this.layers,
  });

  final String id;
  final String title;
  final String subtitle;
  final String gemLabel;
  final Color accentColor;
  final String glbAssetPath;
  final String pngAssetPath;
  final List<List<List<OreType?>>> layers;

  int get height => layers.length;
  int get size => layers.first.length;

  int layerTargetCells(int y) {
    int count = 0;
    for (final List<OreType?> row in layers[y]) {
      for (final OreType? cell in row) {
        if (cell != null) count++;
      }
    }
    return count;
  }

  int get totalTargetCells {
    int count = 0;
    for (int y = 0; y < height; y++) {
      count += layerTargetCells(y);
    }
    return count;
  }

  List<List<OreClue>> rowCluesForLayer(int y) {
    return layers[y].map(_computeLineClues).toList();
  }

  List<List<OreClue>> colCluesForLayer(int y) {
    final List<List<OreClue>> cols = <List<OreClue>>[];
    for (int x = 0; x < size; x++) {
      final List<OreType?> col = <OreType?>[];
      for (int z = 0; z < size; z++) {
        col.add(layers[y][z][x]);
      }
      cols.add(_computeLineClues(col));
    }
    return cols;
  }

  Map<OreType, int> requiredOreCountsForLayer(int y) {
    final Map<OreType, int> counts = <OreType, int>{};
    for (final List<OreType?> row in layers[y]) {
      for (final OreType? cell in row) {
        if (cell != null) {
          counts[cell] = (counts[cell] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  Map<OreType, int> get requiredOreCounts {
    final Map<OreType, int> counts = <OreType, int>{};
    for (int y = 0; y < height; y++) {
      for (final List<OreType?> row in layers[y]) {
        for (final OreType? cell in row) {
          if (cell != null) {
            counts[cell] = (counts[cell] ?? 0) + 1;
          }
        }
      }
    }
    return counts;
  }

  OreType primaryOreForLayer(int y) {
    final Map<OreType, int> counts = requiredOreCountsForLayer(y);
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

  bool isRowSatisfied(int y, int z, List<OreType?> placedRow) {
    for (int x = 0; x < size; x++) {
      if (layers[y][z][x] != placedRow[x]) return false;
    }
    return true;
  }

  bool isColSatisfied(int y, int x, List<List<OreType?>> placedLayer) {
    for (int z = 0; z < size; z++) {
      if (layers[y][z][x] != placedLayer[z][x]) return false;
    }
    return true;
  }

  bool isLayerComplete(int y, List<List<OreType?>> placedLayer) {
    for (int z = 0; z < size; z++) {
      for (int x = 0; x < size; x++) {
        if (layers[y][z][x] != placedLayer[z][x]) return false;
      }
    }
    return true;
  }

  static List<OreClue> _computeLineClues(List<OreType?> line) {
    final List<OreClue> clues = <OreClue>[];
    OreType? currentOre;
    int currentCount = 0;

    for (final OreType? cell in line) {
      if (cell == null) {
        if (currentCount > 0) {
          clues.add(OreClue(count: currentCount, ore: currentOre));
          currentOre = null;
          currentCount = 0;
        }
      } else if (cell == currentOre) {
        currentCount++;
      } else {
        if (currentCount > 0) {
          clues.add(OreClue(count: currentCount, ore: currentOre));
        }
        currentOre = cell;
        currentCount = 1;
      }
    }
    if (currentCount > 0) {
      clues.add(OreClue(count: currentCount, ore: currentOre));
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
    subtitle: '4×4×4 • 4 Katlı Heykel',
    gemLabel: 'Yakut Taşlı Kupa',
    accentColor: Color(0xFFE0245E),
    glbAssetPath: 'assets/models/heart_trophy.glb',
    pngAssetPath: 'assets/models/heart_trophy.png',
    layers: <List<List<OreType?>>>[
      // y = 0
      <List<OreType?>>[
        <OreType?>[null, OreType.obsidian, OreType.obsidian, null],
        <OreType?>[
          OreType.obsidian,
          OreType.gold,
          OreType.gold,
          OreType.obsidian,
        ],
        <OreType?>[
          OreType.obsidian,
          OreType.gold,
          OreType.gold,
          OreType.obsidian,
        ],
        <OreType?>[null, OreType.obsidian, OreType.obsidian, null],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[null, null, null, null],
        <OreType?>[OreType.ruby, OreType.ruby, OreType.ruby, OreType.ruby],
        <OreType?>[OreType.ruby, OreType.ruby, OreType.ruby, OreType.ruby],
        <OreType?>[null, null, null, null],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[null, null, null, null],
        <OreType?>[OreType.ruby, OreType.gold, OreType.gold, OreType.ruby],
        <OreType?>[OreType.ruby, OreType.ruby, OreType.ruby, OreType.ruby],
        <OreType?>[null, null, null, null],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[null, null, null, null],
        <OreType?>[OreType.ruby, null, null, OreType.ruby],
        <OreType?>[OreType.ruby, null, null, OreType.ruby],
        <OreType?>[null, null, null, null],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'crown',
    title: 'Altın Taç',
    subtitle: '4×4×4 • Kraliyet Heykeli',
    gemLabel: 'Altın & Safir Kupa',
    accentColor: Color(0xFFD4AF37),
    glbAssetPath: 'assets/models/crown_trophy.glb',
    pngAssetPath: 'assets/models/crown_trophy.png',
    layers: <List<List<OreType?>>>[
      // y = 0
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.gold,
          OreType.gold,
          OreType.obsidian,
        ],
        <OreType?>[OreType.gold, null, null, OreType.gold],
        <OreType?>[OreType.gold, null, null, OreType.gold],
        <OreType?>[
          OreType.obsidian,
          OreType.gold,
          OreType.gold,
          OreType.obsidian,
        ],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[OreType.gold, OreType.ruby, OreType.ruby, OreType.gold],
        <OreType?>[OreType.emerald, null, null, OreType.emerald],
        <OreType?>[OreType.emerald, null, null, OreType.emerald],
        <OreType?>[OreType.gold, OreType.ruby, OreType.ruby, OreType.gold],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[OreType.gold, null, null, OreType.gold],
        <OreType?>[null, null, null, null],
        <OreType?>[null, null, null, null],
        <OreType?>[OreType.gold, null, null, OreType.gold],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[OreType.diamond, null, null, OreType.diamond],
        <OreType?>[null, null, null, null],
        <OreType?>[null, null, null, null],
        <OreType?>[OreType.diamond, null, null, OreType.diamond],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'crystal',
    title: 'Zümrüt Kule',
    subtitle: '4×4×4 • Tapınak Dikilitaşı',
    gemLabel: 'Zümrüt Kristal Kupa',
    accentColor: Color(0xFF17BF63),
    glbAssetPath: 'assets/models/crystal_trophy.glb',
    pngAssetPath: 'assets/models/crystal_trophy.png',
    layers: <List<List<OreType?>>>[
      // y = 0
      <List<OreType?>>[
        <OreType?>[null, OreType.obsidian, OreType.obsidian, null],
        <OreType?>[
          OreType.obsidian,
          OreType.emerald,
          OreType.emerald,
          OreType.obsidian,
        ],
        <OreType?>[
          OreType.obsidian,
          OreType.emerald,
          OreType.emerald,
          OreType.obsidian,
        ],
        <OreType?>[null, OreType.obsidian, OreType.obsidian, null],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[null, OreType.emerald, OreType.emerald, null],
        <OreType?>[null, OreType.diamond, OreType.diamond, null],
        <OreType?>[null, OreType.diamond, OreType.diamond, null],
        <OreType?>[null, OreType.emerald, OreType.emerald, null],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[null, null, null, null],
        <OreType?>[null, OreType.diamond, OreType.diamond, null],
        <OreType?>[null, OreType.diamond, OreType.diamond, null],
        <OreType?>[null, null, null, null],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[null, null, null, null],
        <OreType?>[null, OreType.emerald, OreType.diamond, null],
        <OreType?>[null, OreType.diamond, OreType.emerald, null],
        <OreType?>[null, null, null, null],
      ],
    ],
  ),
];
