import 'package:flutter/material.dart';

enum OreType { ruby, gold, emerald, sapphire, obsidian }

enum MaterialStyle { wood, stone, metal, glass }

extension OreTypeMeta on OreType {
  String get label {
    switch (this) {
      case OreType.ruby:
        return 'Yakut';
      case OreType.gold:
        return 'Altın';
      case OreType.emerald:
        return 'Zümrüt';
      case OreType.sapphire:
        return 'Safir';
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
      case OreType.sapphire:
        return 'Safir';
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
      case OreType.sapphire:
        return const Color(0xFF326ACE);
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
      case OreType.sapphire:
        return const Color(0xFF82B2FF);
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
      case OreType.sapphire:
        return const Color(0xFF234CA2);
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
      case OreType.sapphire:
        return const Color(0xFF172D61);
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
      case OreType.sapphire:
        return const Color(0xFFC9DDFF);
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
      case OreType.sapphire:
        return const Color(0xFFEFF6FF);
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
      case OreType.sapphire:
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
    this.stage = 1,
    this.level = 1,
    this.materialStyle = MaterialStyle.stone,
  });

  final String id;
  final String title;
  final String subtitle;
  final String gemLabel;
  final Color accentColor;
  final String glbAssetPath;
  final String pngAssetPath;
  final List<List<List<OreType?>>> layers;
  final int stage;
  final int level;
  final MaterialStyle materialStyle;

  int get height => layers.length;
  int get depth => layers.first.length;
  int get size => layers.first.first.length;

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
      for (int z = 0; z < depth; z++) {
        col.add(layers[y][z][x]);
      }
      cols.add(_computeLineClues(col));
    }
    return cols;
  }

  /// Clues per column across all vertical tiers (top tier down to bottom tier).
  List<List<OreClue>> get colClues {
    final List<List<OreClue>> cols = <List<OreClue>>[];
    for (int x = 0; x < size; x++) {
      final List<OreType?> col = <OreType?>[];
      for (int y = height - 1; y >= 0; y--) {
        col.add(layers[y][0][x]);
      }
      cols.add(_computeLineClues(col));
    }
    return cols;
  }

  /// Whether column [x] across all 5 vertical tiers matches the target sculpture.
  bool isFullColSatisfied(
    int x,
    List<bool> confirmedLayers,
    List<List<List<OreType?>>> draftLayers,
  ) {
    for (int y = 0; y < height; y++) {
      final OreType? placed = confirmedLayers[y]
          ? layers[y][0][x]
          : draftLayers[y][0][x];
      if (placed != layers[y][0][x]) return false;
    }
    return true;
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
    for (int z = 0; z < depth; z++) {
      if (layers[y][z][x] != placedLayer[z][x]) return false;
    }
    return true;
  }

  bool isLayerComplete(int y, List<List<OreType?>> placedLayer) {
    for (int z = 0; z < depth; z++) {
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
    subtitle: '5×5×1 · Kraliyet Kupası',
    gemLabel: 'Yakut Kalp',
    accentColor: Color(0xFFFF3A5C),
    glbAssetPath: 'assets/models/heart_trophy.glb',
    pngAssetPath: 'assets/models/heart_trophy.png',
    stage: 1,
    level: 1,
    materialStyle: MaterialStyle.wood,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[null, null, OreType.ruby, null, null],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[null, OreType.ruby, OreType.ruby, OreType.ruby, null],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
        ],
      ],
      // y = 4 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[null, OreType.ruby, null, OreType.ruby, null],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'crystal',
    title: 'Zümrüt Elmas',
    subtitle: '5×5×1 · Zümrüt Kristal',
    gemLabel: 'Zümrüt Elmas Kupa',
    accentColor: Color(0xFF17BF63),
    glbAssetPath: 'assets/models/crystal_trophy.glb',
    pngAssetPath: 'assets/models/crystal_trophy.png',
    stage: 1,
    level: 2,
    materialStyle: MaterialStyle.stone,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[null, null, OreType.emerald, null, null],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          null,
        ],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          null,
        ],
      ],
      // y = 4 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[null, null, OreType.emerald, null, null],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'crown',
    title: 'Altın Taç',
    subtitle: '5×5×1 · Kraliyet Heykeli',
    gemLabel: 'Altın & Safir Kupa',
    accentColor: Color(0xFFFD4F37),
    glbAssetPath: 'assets/models/crown_trophy.glb',
    pngAssetPath: 'assets/models/crown_trophy.png',
    stage: 1,
    level: 3,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[null, OreType.gold, OreType.gold, OreType.gold, null],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[
          OreType.gold,
          OreType.gold,
          OreType.gold,
          OreType.gold,
          OreType.gold,
        ],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          OreType.gold,
          OreType.gold,
          OreType.gold,
          OreType.gold,
          OreType.gold,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[OreType.gold, null, OreType.gold, null, OreType.gold],
      ],
      // y = 4 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[
          OreType.sapphire,
          null,
          OreType.ruby,
          null,
          OreType.sapphire,
        ],
      ],
    ],
  ),
  // Stage 2 (7x7)
  NonogramPuzzle(
    id: 'sailboat',
    title: 'Yelkenli',
    subtitle: '7×7×1 · Denizci Kupası',
    gemLabel: 'Taş & Safir Yelkenli',
    accentColor: Color(0xFF59E0B8),
    glbAssetPath: 'assets/models/sailboat_trophy.glb',
    pngAssetPath: 'assets/models/sailboat_trophy.png',
    stage: 2,
    level: 1,
    materialStyle: MaterialStyle.stone,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
        ],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.gold,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
        ],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[null, null, null, OreType.obsidian, null, null, null],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.obsidian,
          OreType.sapphire,
          null,
          null,
        ],
      ],
      // y = 4
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.obsidian,
          OreType.sapphire,
          OreType.sapphire,
          null,
        ],
      ],
      // y = 5
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.obsidian,
          null,
          null,
          null,
        ],
      ],
      // y = 6 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.obsidian,
          OreType.gold,
          null,
          null,
        ],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'tree',
    title: 'Zümrüt Ağaç',
    subtitle: '7×7×1 · Orman Muhafızı',
    gemLabel: 'Metal & Zümrüt Ağaç',
    accentColor: Color(0xFF17BF63),
    glbAssetPath: 'assets/models/tree_trophy.glb',
    pngAssetPath: 'assets/models/tree_trophy.png',
    stage: 2,
    level: 2,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          null,
          null,
        ],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[null, null, null, OreType.obsidian, null, null, null],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.obsidian,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          OreType.emerald,
          OreType.emerald,
          OreType.gold,
          OreType.emerald,
          OreType.gold,
          OreType.emerald,
          OreType.emerald,
        ],
      ],
      // y = 4
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          null,
        ],
      ],
      // y = 5
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.emerald,
          OreType.emerald,
          OreType.gold,
          OreType.emerald,
          OreType.emerald,
          null,
        ],
      ],
      // y = 6 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[null, null, null, OreType.emerald, null, null, null],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'house',
    title: 'Kristal Ev',
    subtitle: '7×7×1 · Cam Köşk',
    gemLabel: 'Cam & Yakut Köşk',
    accentColor: Color(0xFF82B2FF),
    glbAssetPath: 'assets/models/house_trophy.glb',
    pngAssetPath: 'assets/models/house_trophy.png',
    stage: 2,
    level: 3,
    materialStyle: MaterialStyle.glass,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.obsidian,
          OreType.sapphire,
          OreType.sapphire,
          null,
        ],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.sapphire,
          OreType.gold,
          OreType.obsidian,
          OreType.gold,
          OreType.sapphire,
          null,
        ],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          null,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
        ],
      ],
      // y = 4
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
        ],
      ],
      // y = 5
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
          null,
        ],
      ],
      // y = 6 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.ruby,
          null,
          OreType.obsidian,
          null,
        ],
      ],
    ],
  ),
  // Stage 3 (9x9)
  NonogramPuzzle(
    id: 'lighthouse',
    title: 'Deniz Feneri',
    subtitle: '9×9×1 · Metal Kule',
    gemLabel: 'Metal & Altın Fener',
    accentColor: Color(0xFFFCD34D),
    glbAssetPath: 'assets/models/lighthouse_trophy.glb',
    pngAssetPath: 'assets/models/lighthouse_trophy.png',
    stage: 3,
    level: 1,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
        ],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          null,
          null,
        ],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
          null,
          null,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          null,
          null,
          null,
        ],
      ],
      // y = 4
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
          null,
          null,
        ],
      ],
      // y = 5
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          null,
          null,
        ],
      ],
      // y = 6
      <List<OreType?>>[
        <OreType?>[
          OreType.gold,
          OreType.gold,
          null,
          OreType.gold,
          OreType.gold,
          OreType.gold,
          null,
          OreType.gold,
          OreType.gold,
        ],
      ],
      // y = 7
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
          null,
          null,
        ],
      ],
      // y = 8 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.ruby,
          null,
          null,
          null,
          null,
        ],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'rocket',
    title: 'Cam Roket',
    subtitle: '9×9×1 · Uzay Kristali',
    gemLabel: 'Cam & Safir Roket',
    accentColor: Color(0xFF82B2FF),
    glbAssetPath: 'assets/models/rocket_trophy.glb',
    pngAssetPath: 'assets/models/rocket_trophy.png',
    stage: 3,
    level: 2,
    materialStyle: MaterialStyle.glass,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.gold,
          null,
          OreType.ruby,
          OreType.gold,
          OreType.ruby,
          null,
          OreType.gold,
          null,
        ],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.ruby,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.ruby,
          null,
        ],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.ruby,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.ruby,
          OreType.ruby,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.gold,
          OreType.sapphire,
          OreType.sapphire,
          null,
          null,
        ],
      ],
      // y = 4
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.gold,
          OreType.gold,
          OreType.gold,
          OreType.sapphire,
          null,
          null,
        ],
      ],
      // y = 5
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.gold,
          OreType.sapphire,
          OreType.sapphire,
          null,
          null,
        ],
      ],
      // y = 6
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          null,
          null,
          null,
        ],
      ],
      // y = 7
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
          null,
          null,
        ],
      ],
      // y = 8 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.ruby,
          null,
          null,
          null,
          null,
        ],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'butterfly',
    title: 'Kristal Kelebek',
    subtitle: '9×9×1 · Büyük Final',
    gemLabel: 'Cam & Yakut Kelebek',
    accentColor: Color(0xFFFF3A5C),
    glbAssetPath: 'assets/models/butterfly_trophy.glb',
    pngAssetPath: 'assets/models/butterfly_trophy.png',
    stage: 3,
    level: 3,
    materialStyle: MaterialStyle.glass,
    layers: <List<List<OreType?>>>[
      // y = 0 (Alt Taban)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.sapphire,
          OreType.sapphire,
          null,
          OreType.obsidian,
          null,
          OreType.sapphire,
          OreType.sapphire,
          null,
        ],
      ],
      // y = 1
      <List<OreType?>>[
        <OreType?>[
          OreType.sapphire,
          OreType.emerald,
          OreType.sapphire,
          null,
          OreType.obsidian,
          null,
          OreType.sapphire,
          OreType.emerald,
          OreType.sapphire,
        ],
      ],
      // y = 2
      <List<OreType?>>[
        <OreType?>[
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          null,
          OreType.obsidian,
          null,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
        ],
      ],
      // y = 3
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.sapphire,
          OreType.obsidian,
          OreType.sapphire,
          null,
          null,
          null,
        ],
      ],
      // y = 4
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
          OreType.obsidian,
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
        ],
      ],
      // y = 5
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.gold,
          OreType.ruby,
          OreType.ruby,
          OreType.obsidian,
          OreType.ruby,
          OreType.ruby,
          OreType.gold,
          OreType.ruby,
        ],
      ],
      // y = 6
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          null,
          OreType.obsidian,
          null,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
        ],
      ],
      // y = 7
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.obsidian,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 8 (Üst Zirve)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.gold,
          null,
          OreType.gold,
          null,
          null,
          null,
        ],
      ],
    ],
  ),
];
