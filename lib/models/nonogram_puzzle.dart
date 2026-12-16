import 'package:flutter/material.dart';

part 'pixel_models.dart';

enum OreType {
  ruby,
  gold,
  emerald,
  sapphire,
  obsidian,
  amethyst,
  amber,
  turquoise,
  pearl,
  rose,
  copper,
  jade,
  silver,
  garnet,
}

final List<OreType> nanogramOres = OreType.values
    .take(10)
    .toList(growable: false);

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
      case OreType.amethyst:
        return 'Ametist';
      case OreType.amber:
        return 'Kehribar';
      case OreType.turquoise:
        return 'Turkuaz';
      case OreType.pearl:
        return 'İnci';
      case OreType.rose:
        return 'Pembe Kuvars';
      case OreType.copper:
        return 'Bakır';
      case OreType.jade:
        return 'Yeşim';
      case OreType.silver:
        return 'Gümüş';
      case OreType.garnet:
        return 'Lal';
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
      case OreType.amethyst:
        return 'Ametist';
      case OreType.amber:
        return 'Kehrib.';
      case OreType.turquoise:
        return 'Turkuaz';
      case OreType.pearl:
        return 'İnci';
      case OreType.rose:
        return 'Kuvars';
      case OreType.copper:
        return 'Bakır';
      case OreType.jade:
        return 'Yeşim';
      case OreType.silver:
        return 'Gümüş';
      case OreType.garnet:
        return 'Lal';
    }
  }

  Color get baseColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFFEF4444);
      case OreType.gold:
        return const Color(0xFFFACC15);
      case OreType.emerald:
        return const Color(0xFF84CC16);
      case OreType.sapphire:
        return const Color(0xFF2563EB);
      case OreType.obsidian:
        return const Color(0xFF18181B);
      case OreType.amethyst:
        return const Color(0xFF8B5CF6);
      case OreType.amber:
        return const Color(0xFFF97316);
      case OreType.turquoise:
        return const Color(0xFF06B6D4);
      case OreType.pearl:
        return const Color(0xFFF8FAFC);
      case OreType.rose:
        return const Color(0xFFEC4899);
      case OreType.copper:
        return const Color(0xFFB85D3B);
      case OreType.jade:
        return const Color(0xFF2E6F5E);
      case OreType.silver:
        return const Color(0xFF9EA7B3);
      case OreType.garnet:
        return const Color(0xFF7A1C32);
    }
  }

  Color get topColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFFF87171);
      case OreType.gold:
        return const Color(0xFFFEF08A);
      case OreType.emerald:
        return const Color(0xFFBEF264);
      case OreType.sapphire:
        return const Color(0xFF60A5FA);
      case OreType.obsidian:
        return const Color(0xFF3F3F46);
      case OreType.amethyst:
        return const Color(0xFFA78BFA);
      case OreType.amber:
        return const Color(0xFFFB923C);
      case OreType.turquoise:
        return const Color(0xFF67E8F9);
      case OreType.pearl:
        return const Color(0xFFFFFFFF);
      case OreType.rose:
        return const Color(0xFFF472B6);
      case OreType.copper:
        return const Color(0xFFD9805B);
      case OreType.jade:
        return const Color(0xFF47947F);
      case OreType.silver:
        return const Color(0xFFC4CCD6);
      case OreType.garnet:
        return const Color(0xFFA32B47);
    }
  }

  Color get sideColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFFB91C1C);
      case OreType.gold:
        return const Color(0xFFCA8A04);
      case OreType.emerald:
        return const Color(0xFF4D7C0F);
      case OreType.sapphire:
        return const Color(0xFF1D4ED8);
      case OreType.obsidian:
        return const Color(0xFF09090B);
      case OreType.amethyst:
        return const Color(0xFF6D28D9);
      case OreType.amber:
        return const Color(0xFFC2410C);
      case OreType.turquoise:
        return const Color(0xFF0E7490);
      case OreType.pearl:
        return const Color(0xFFCBD5E1);
      case OreType.rose:
        return const Color(0xFFBE185D);
      case OreType.copper:
        return const Color(0xFF8E4124);
      case OreType.jade:
        return const Color(0xFF1F5244);
      case OreType.silver:
        return const Color(0xFF77808C);
      case OreType.garnet:
        return const Color(0xFF591122);
    }
  }

  Color get darkColor {
    switch (this) {
      case OreType.ruby:
        return const Color(0xFF7F1D1D);
      case OreType.gold:
        return const Color(0xFF713F12);
      case OreType.emerald:
        return const Color(0xFF365314);
      case OreType.sapphire:
        return const Color(0xFF1E3A8A);
      case OreType.obsidian:
        return const Color(0xFF000000);
      case OreType.amethyst:
        return const Color(0xFF4C1D95);
      case OreType.amber:
        return const Color(0xFF7C2D12);
      case OreType.turquoise:
        return const Color(0xFF164E63);
      case OreType.pearl:
        return const Color(0xFF64748B);
      case OreType.rose:
        return const Color(0xFF831843);
      case OreType.copper:
        return const Color(0xFF5C2612);
      case OreType.jade:
        return const Color(0xFF12332A);
      case OreType.silver:
        return const Color(0xFF4E5661);
      case OreType.garnet:
        return const Color(0xFF380814);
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
      case OreType.amethyst:
        return const Color(0xFFF3E8FF);
      case OreType.amber:
        return const Color(0xFFFFEDD5);
      case OreType.turquoise:
        return const Color(0xFFCFFAFE);
      case OreType.pearl:
        return const Color(0xFFFFFFFF);
      case OreType.rose:
        return const Color(0xFFFCE7F3);
      case OreType.copper:
        return const Color(0xFFFFD8C4);
      case OreType.jade:
        return const Color(0xFFC2EDE0);
      case OreType.silver:
        return const Color(0xFFF0F4F8);
      case OreType.garnet:
        return const Color(0xFFFFC9D6);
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
      case OreType.amethyst:
        return const Color(0xFFFAF5FF);
      case OreType.amber:
        return const Color(0xFFFFF7ED);
      case OreType.turquoise:
        return const Color(0xFFECFEFF);
      case OreType.pearl:
        return const Color(0xFFFFFFFF);
      case OreType.rose:
        return const Color(0xFFFDF2F8);
      case OreType.copper:
        return const Color(0xFFFFEDE3);
      case OreType.jade:
        return const Color(0xFFE0F7F0);
      case OreType.silver:
        return const Color(0xFFFFFFFF);
      case OreType.garnet:
        return const Color(0xFFFFE5EC);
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
      case OreType.amethyst:
        return 606;
      case OreType.amber:
        return 707;
      case OreType.turquoise:
        return 808;
      case OreType.pearl:
        return 909;
      case OreType.rose:
        return 1010;
      case OreType.copper:
        return 1111;
      case OreType.jade:
        return 1212;
      case OreType.silver:
        return 1313;
      case OreType.garnet:
        return 1414;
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
    this.classic = false,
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
  final bool classic;

  // Only these two pictures need starting marks for line-by-line deduction.
  // Coordinates use the same bottom-up indexing as the 3D grid.
  List<(int, int)> get initialCrosses => !classic
      ? const []
      : switch (id) {
          'butterfly' => const [(0, 0), (0, 8)],
          'phoenix' => const [(6, 3)],
          _ => const [],
        };

  bool accepts(int row, int col, OreType? ore) {
    final target = layers[row].single[col];
    return classic && ore == crossMark ? target == null : target == ore;
  }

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

// Silver is outside the ten puzzle ores. It represents a white X only
// on clue boards and never counts towards the picture or its score.
const crossMark = OreType.silver;
final List<NonogramPuzzle> classicPuzzles = List.unmodifiable([
  for (final p in kBuiltInPuzzles)
    NonogramPuzzle(
      classic: true,
      id: p.id,
      title: p.title,
      subtitle: p.subtitle,
      gemLabel: p.gemLabel,
      accentColor: p.accentColor,
      glbAssetPath: p.glbAssetPath,
      pngAssetPath: p.pngAssetPath,
      stage: p.stage,
      level: p.level,
      materialStyle: p.materialStyle,
      layers: p.stage == 1
          ? [
              for (final slice in p.layers)
                [
                  [
                    for (final ore in slice.single)
                      if (ore == null) null else OreType.obsidian,
                  ],
                ],
            ]
          : p.layers,
    ),
]);

final List<NonogramPuzzle> kBuiltInPuzzles = List.unmodifiable([
  ..._originalPuzzles,
  for (final (i, art) in _pixelArt.indexed)
    _pixelPuzzle(_originalPuzzles.length + i, art.id, art.title, art.rows),
]);

NonogramPuzzle _pixelPuzzle(
  int index,
  String id,
  String title,
  List<String> rows,
) {
  const codes = 'RGEBKPATWS';
  final layers = [
    for (final row in rows.reversed)
      [
        [
          for (final c in row.split(''))
            c == '.' ? null : nanogramOres[codes.indexOf(c)],
        ],
      ],
  ];
  final colors = layers.expand((l) => l.single).whereType<OreType>().toSet();
  final n = rows.length;
  return NonogramPuzzle(
    id: id,
    title: title,
    gemLabel: title,
    subtitle: '$n×$n×1 • ${colors.length} Cevher • Metal',
    stage: index ~/ 3 + 1,
    level: index % 3 + 1,
    accentColor: colors.firstWhere((c) => c != OreType.obsidian).baseColor,
    glbAssetPath: 'assets/models/${id}_trophy.glb',
    pngAssetPath: 'assets/images/trophy_preview.png',
    materialStyle: MaterialStyle.metal,
    layers: layers,
  );
}

const _originalPuzzles = <NonogramPuzzle>[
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
    materialStyle: MaterialStyle.metal,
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
    materialStyle: MaterialStyle.metal,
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
    materialStyle: MaterialStyle.metal,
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
    materialStyle: MaterialStyle.metal,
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
    materialStyle: MaterialStyle.metal,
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
    materialStyle: MaterialStyle.metal,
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
  // ── STAGE 4: 11×11×1 (10 Cevher) ───────────────────────────────────────────
  NonogramPuzzle(
    id: 'phoenix',
    title: 'Anka Kuşu',
    subtitle: '11×11×1 • 10 Cevher • Metal',
    gemLabel: 'Anka',
    accentColor: Color(0xFFF97316),
    glbAssetPath: 'assets/models/phoenix_trophy.glb',
    pngAssetPath: 'assets/images/trophy_preview.png',
    stage: 4,
    level: 1,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Kuyruk Uçları)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.rose,
          OreType.amber,
          OreType.gold,
          OreType.amber,
          OreType.rose,
          null,
          null,
          null,
        ],
      ],
      // y = 1 (Kuyruk)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.ruby,
          OreType.amber,
          OreType.ruby,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 2 (Alt Kanat & Gövde)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.emerald,
          OreType.turquoise,
          OreType.ruby,
          OreType.gold,
          OreType.ruby,
          OreType.turquoise,
          OreType.emerald,
          null,
          null,
        ],
      ],
      // y = 3 (Kanatlar Açılıyor)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.sapphire,
          OreType.amber,
          OreType.ruby,
          OreType.amber,
          OreType.pearl,
          OreType.amber,
          OreType.ruby,
          OreType.amber,
          OreType.sapphire,
          null,
        ],
      ],
      // y = 4 (Geniş Kanatlar)
      <List<OreType?>>[
        <OreType?>[
          OreType.amethyst,
          OreType.ruby,
          OreType.amber,
          OreType.gold,
          OreType.ruby,
          OreType.pearl,
          OreType.ruby,
          OreType.gold,
          OreType.amber,
          OreType.ruby,
          OreType.amethyst,
        ],
      ],
      // y = 5 (Üst Kanatlar)
      <List<OreType?>>[
        <OreType?>[
          OreType.gold,
          OreType.amber,
          OreType.rose,
          null,
          OreType.ruby,
          OreType.amber,
          OreType.ruby,
          null,
          OreType.rose,
          OreType.amber,
          OreType.gold,
        ],
      ],
      // y = 6 (Kanat Uçları)
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.gold,
          null,
          null,
          null,
          OreType.ruby,
          null,
          null,
          null,
          OreType.gold,
          OreType.ruby,
        ],
      ],
      // y = 7 (Boyun)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          null,
          OreType.amber,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 8 (Baş & Gaga)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.ruby,
          OreType.obsidian,
          OreType.gold,
          OreType.gold,
          null,
          null,
          null,
        ],
      ],
      // y = 9 (Baş Üstü)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.rose,
          OreType.ruby,
          OreType.amber,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 10 (Ateş Tacı)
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
          null,
          null,
        ],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'castle',
    title: 'Kristal Kale',
    subtitle: '11×11×1 • 10 Cevher • Metal',
    gemLabel: 'Kale',
    accentColor: Color(0xFFA855F7),
    glbAssetPath: 'assets/models/castle_trophy.glb',
    pngAssetPath: 'assets/images/trophy_preview.png',
    stage: 4,
    level: 2,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Zemin & Çim)
      <List<OreType?>>[
        <OreType?>[
          OreType.emerald,
          OreType.pearl,
          OreType.pearl,
          OreType.obsidian,
          OreType.amber,
          OreType.amber,
          OreType.amber,
          OreType.obsidian,
          OreType.pearl,
          OreType.pearl,
          OreType.emerald,
        ],
      ],
      // y = 1 (Alt Sur & Kapı)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.pearl,
          OreType.sapphire,
          OreType.pearl,
          OreType.amber,
          OreType.gold,
          OreType.amber,
          OreType.pearl,
          OreType.sapphire,
          OreType.pearl,
          null,
        ],
      ],
      // y = 2 (Ana Duvar)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.pearl,
          OreType.pearl,
          OreType.pearl,
          OreType.obsidian,
          OreType.amber,
          OreType.obsidian,
          OreType.pearl,
          OreType.pearl,
          OreType.pearl,
          null,
        ],
      ],
      // y = 3 (Pencereler)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.turquoise,
          OreType.pearl,
          OreType.ruby,
          OreType.pearl,
          OreType.pearl,
          OreType.pearl,
          OreType.ruby,
          OreType.pearl,
          OreType.turquoise,
          null,
        ],
      ],
      // y = 4 (Üst Sur)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.pearl,
          OreType.sapphire,
          OreType.pearl,
          OreType.pearl,
          OreType.gold,
          OreType.pearl,
          OreType.pearl,
          OreType.sapphire,
          OreType.pearl,
          null,
        ],
      ],
      // y = 5 (Mazgallar)
      <List<OreType?>>[
        <OreType?>[
          OreType.amethyst,
          OreType.pearl,
          OreType.amethyst,
          null,
          OreType.pearl,
          OreType.amethyst,
          OreType.pearl,
          null,
          OreType.amethyst,
          OreType.pearl,
          OreType.amethyst,
        ],
      ],
      // y = 6 (Kuleler)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.amethyst,
          null,
          null,
          OreType.pearl,
          OreType.turquoise,
          OreType.pearl,
          null,
          null,
          OreType.amethyst,
          null,
        ],
      ],
      // y = 7 (Kule Çatıları)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.rose,
          null,
          null,
          OreType.amethyst,
          OreType.amethyst,
          OreType.amethyst,
          null,
          null,
          OreType.rose,
          null,
        ],
      ],
      // y = 8 (Orta Çatı)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.rose,
          OreType.amethyst,
          OreType.rose,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 9 (Kule Ucu)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          null,
          OreType.gold,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 10 (Bayrak)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          null,
          OreType.ruby,
          OreType.gold,
          null,
          null,
          null,
          null,
        ],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'robot',
    title: 'Piksel Robot',
    subtitle: '11×11×1 • 10 Cevher • Metal',
    gemLabel: 'Robot',
    accentColor: Color(0xFF06B6D4),
    glbAssetPath: 'assets/models/robot_trophy.glb',
    pngAssetPath: 'assets/images/trophy_preview.png',
    stage: 4,
    level: 3,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Ayaklar)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.obsidian,
          OreType.gold,
          null,
          null,
          null,
          OreType.gold,
          OreType.obsidian,
          OreType.obsidian,
          null,
        ],
      ],
      // y = 1 (Bacaklar)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.sapphire,
          null,
          null,
          null,
          OreType.sapphire,
          OreType.sapphire,
          null,
          null,
        ],
      ],
      // y = 2 (Alt Gövde)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.turquoise,
          OreType.turquoise,
          OreType.pearl,
          OreType.amethyst,
          OreType.gold,
          OreType.amethyst,
          OreType.pearl,
          OreType.turquoise,
          OreType.turquoise,
          null,
        ],
      ],
      // y = 3 (Gövde Orta)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.turquoise,
          OreType.sapphire,
          OreType.pearl,
          OreType.emerald,
          OreType.amber,
          OreType.rose,
          OreType.pearl,
          OreType.sapphire,
          OreType.turquoise,
          OreType.obsidian,
        ],
      ],
      // y = 4 (Kalp Çekirdeği)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.turquoise,
          OreType.sapphire,
          OreType.pearl,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.pearl,
          OreType.sapphire,
          OreType.turquoise,
          OreType.obsidian,
        ],
      ],
      // y = 5 (Omuzlar)
      <List<OreType?>>[
        <OreType?>[
          OreType.gold,
          OreType.turquoise,
          OreType.turquoise,
          OreType.turquoise,
          OreType.pearl,
          OreType.gold,
          OreType.pearl,
          OreType.turquoise,
          OreType.turquoise,
          OreType.turquoise,
          OreType.gold,
        ],
      ],
      // y = 6 (Boyun)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 7 (Çene & Ağız)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.turquoise,
          OreType.pearl,
          OreType.rose,
          OreType.gold,
          OreType.rose,
          OreType.pearl,
          OreType.turquoise,
          null,
          null,
        ],
      ],
      // y = 8 (Gözler)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.ruby,
          OreType.turquoise,
          OreType.amber,
          OreType.pearl,
          OreType.pearl,
          OreType.pearl,
          OreType.emerald,
          OreType.turquoise,
          OreType.ruby,
          null,
        ],
      ],
      // y = 9 (Alın)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.turquoise,
          OreType.turquoise,
          OreType.amethyst,
          OreType.gold,
          OreType.amethyst,
          OreType.turquoise,
          OreType.turquoise,
          null,
          null,
        ],
      ],
      // y = 10 (Anten)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          null,
          OreType.ruby,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
    ],
  ),

  // ── STAGE 5: 13×13×1 (10 Cevher) ───────────────────────────────────────────
  NonogramPuzzle(
    id: 'dragon',
    title: 'Ejderha',
    subtitle: '13×13×1 • 10 Cevher • Metal',
    gemLabel: 'Ejderha',
    accentColor: Color(0xFF84CC16),
    glbAssetPath: 'assets/models/dragon_trophy.glb',
    pngAssetPath: 'assets/images/trophy_preview.png',
    stage: 5,
    level: 1,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Pençeler & Kuyruk Ucu)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.gold,
          null,
          OreType.obsidian,
          OreType.gold,
          null,
          null,
          OreType.obsidian,
          OreType.gold,
          null,
          null,
          OreType.ruby,
          OreType.amber,
        ],
      ],
      // y = 1 (Bacaklar & Kuyruk)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.emerald,
          OreType.emerald,
          OreType.turquoise,
          null,
          null,
          OreType.emerald,
          OreType.turquoise,
          null,
          null,
          OreType.emerald,
          OreType.emerald,
          null,
        ],
      ],
      // y = 2 (Alt Gövde)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.emerald,
          OreType.gold,
          OreType.amber,
          OreType.amber,
          OreType.gold,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.turquoise,
          null,
          null,
        ],
      ],
      // y = 3 (Gövde)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.sapphire,
          OreType.emerald,
          OreType.gold,
          OreType.amber,
          OreType.gold,
          OreType.emerald,
          OreType.sapphire,
          OreType.turquoise,
          null,
          null,
          null,
        ],
      ],
      // y = 4 (Göğüs & Sırt)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.sapphire,
          OreType.emerald,
          OreType.emerald,
          OreType.gold,
          OreType.emerald,
          OreType.sapphire,
          OreType.amethyst,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 5 (Boyun & Kanat Tabanı)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.amethyst,
          OreType.sapphire,
          OreType.turquoise,
          OreType.emerald,
          OreType.emerald,
          OreType.amethyst,
          OreType.rose,
          OreType.ruby,
          OreType.amber,
          null,
          null,
          null,
        ],
      ],
      // y = 6 (Ateş & Kanat)
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.amber,
          OreType.gold,
          OreType.emerald,
          OreType.turquoise,
          OreType.amethyst,
          OreType.rose,
          OreType.ruby,
          OreType.amber,
          OreType.gold,
          OreType.ruby,
          null,
          null,
        ],
      ],
      // y = 7 (Kafa Alt & Kanat)
      <List<OreType?>>[
        <OreType?>[
          OreType.amber,
          OreType.gold,
          OreType.pearl,
          OreType.emerald,
          OreType.emerald,
          null,
          OreType.amethyst,
          OreType.rose,
          OreType.ruby,
          OreType.amber,
          OreType.gold,
          OreType.ruby,
          null,
        ],
      ],
      // y = 8 (Kafa & Kanat Ortası)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.emerald,
          OreType.emerald,
          OreType.obsidian,
          OreType.emerald,
          null,
          OreType.sapphire,
          OreType.amethyst,
          OreType.rose,
          OreType.ruby,
          OreType.amber,
          OreType.gold,
          null,
        ],
      ],
      // y = 9 (Göz & Kanat Üstü)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.emerald,
          OreType.pearl,
          OreType.emerald,
          OreType.turquoise,
          null,
          OreType.sapphire,
          OreType.amethyst,
          OreType.rose,
          OreType.ruby,
          null,
          null,
        ],
      ],
      // y = 10 (Boynuzlar & Kanat Ucu)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.gold,
          OreType.obsidian,
          OreType.gold,
          null,
          null,
          null,
          OreType.sapphire,
          OreType.amethyst,
          null,
          null,
          null,
        ],
      ],
      // y = 11 (Boynuz Ucu)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.amber,
          OreType.gold,
          OreType.pearl,
          null,
          null,
          null,
          OreType.obsidian,
          null,
          null,
          null,
        ],
      ],
      // y = 12 (Tepe)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.pearl,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'locomotive',
    title: 'Lokomotif',
    subtitle: '13×13×1 • 10 Cevher • Metal',
    gemLabel: 'Lokomotif',
    accentColor: Color(0xFFEF4444),
    glbAssetPath: 'assets/models/locomotive_trophy.glb',
    pngAssetPath: 'assets/images/trophy_preview.png',
    stage: 5,
    level: 2,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Raylar)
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
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
          OreType.obsidian,
        ],
      ],
      // y = 1 (Tekerlekler)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.pearl,
          OreType.obsidian,
          null,
          OreType.obsidian,
          OreType.pearl,
          OreType.obsidian,
          null,
          OreType.obsidian,
          OreType.pearl,
          OreType.obsidian,
          null,
        ],
      ],
      // y = 2 (Şasi & Tekerlek Üstü)
      <List<OreType?>>[
        <OreType?>[
          OreType.ruby,
          OreType.gold,
          OreType.obsidian,
          OreType.gold,
          OreType.ruby,
          OreType.gold,
          OreType.obsidian,
          OreType.gold,
          OreType.ruby,
          OreType.gold,
          OreType.obsidian,
          OreType.gold,
          OreType.amber,
        ],
      ],
      // y = 3 (Alt Gövde & Mahmuz)
      <List<OreType?>>[
        <OreType?>[
          OreType.amber,
          OreType.ruby,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.sapphire,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.emerald,
          OreType.ruby,
        ],
      ],
      // y = 4 (Kazan & Kabin)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.gold,
          OreType.ruby,
          OreType.turquoise,
          OreType.sapphire,
          OreType.turquoise,
          OreType.sapphire,
          OreType.turquoise,
          OreType.emerald,
          OreType.gold,
          OreType.gold,
          OreType.emerald,
          OreType.ruby,
        ],
      ],
      // y = 5 (Kazan Ortası & Kabin)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.pearl,
          OreType.ruby,
          OreType.sapphire,
          OreType.amethyst,
          OreType.sapphire,
          OreType.amethyst,
          OreType.sapphire,
          OreType.emerald,
          OreType.pearl,
          OreType.turquoise,
          OreType.emerald,
          null,
        ],
      ],
      // y = 6 (Kazan Üstü & Pencere)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.gold,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.ruby,
          OreType.emerald,
          OreType.pearl,
          OreType.turquoise,
          OreType.emerald,
          null,
        ],
      ],
      // y = 7 (Baca Tabanı & Kabin Çatısı)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.obsidian,
          OreType.obsidian,
          null,
          OreType.gold,
          OreType.amber,
          null,
          OreType.rose,
          OreType.rose,
          OreType.rose,
          OreType.rose,
          OreType.rose,
        ],
      ],
      // y = 8 (Baca)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.obsidian,
          OreType.amber,
          null,
          null,
          null,
          null,
          null,
          OreType.amethyst,
          OreType.amethyst,
          null,
          null,
        ],
      ],
      // y = 9 (Baca Ağzı)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.gold,
          OreType.obsidian,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 10 (Duman Alt)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.pearl,
          OreType.pearl,
          OreType.turquoise,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 11 (Duman Orta)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          OreType.pearl,
          OreType.pearl,
          OreType.pearl,
          OreType.turquoise,
          null,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
      // y = 12 (Duman Üst)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          null,
          null,
          OreType.pearl,
          OreType.pearl,
          OreType.pearl,
          OreType.pearl,
          null,
          null,
          null,
          null,
          null,
        ],
      ],
    ],
  ),
  NonogramPuzzle(
    id: 'owl',
    title: 'Baykuş',
    subtitle: '13×13×1 • 10 Cevher • Metal',
    gemLabel: 'Baykuş',
    accentColor: Color(0xFF8B5CF6),
    glbAssetPath: 'assets/models/owl_trophy.glb',
    pngAssetPath: 'assets/images/trophy_preview.png',
    stage: 5,
    level: 3,
    materialStyle: MaterialStyle.metal,
    layers: <List<List<OreType?>>>[
      // y = 0 (Pençeler & Dal)
      <List<OreType?>>[
        <OreType?>[
          OreType.amber,
          OreType.amber,
          OreType.gold,
          OreType.gold,
          OreType.amber,
          OreType.amber,
          OreType.amber,
          OreType.amber,
          OreType.amber,
          OreType.gold,
          OreType.gold,
          OreType.amber,
          OreType.amber,
        ],
      ],
      // y = 1 (Kuyruk & Alt Gövde)
      <List<OreType?>>[
        <OreType?>[
          null,
          null,
          OreType.obsidian,
          OreType.amethyst,
          OreType.sapphire,
          OreType.turquoise,
          OreType.pearl,
          OreType.turquoise,
          OreType.sapphire,
          OreType.amethyst,
          OreType.obsidian,
          null,
          null,
        ],
      ],
      // y = 2 (Alt Gövde & Kanat Uçları)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.sapphire,
          OreType.emerald,
          OreType.pearl,
          OreType.gold,
          OreType.rose,
          OreType.gold,
          OreType.pearl,
          OreType.emerald,
          OreType.sapphire,
          OreType.obsidian,
          null,
        ],
      ],
      // y = 3 (Gövde & Kanatlar)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.amethyst,
          OreType.sapphire,
          OreType.turquoise,
          OreType.pearl,
          OreType.amber,
          OreType.ruby,
          OreType.amber,
          OreType.pearl,
          OreType.turquoise,
          OreType.sapphire,
          OreType.amethyst,
          null,
        ],
      ],
      // y = 4 (Orta Gövde)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.amethyst,
          OreType.emerald,
          OreType.turquoise,
          OreType.pearl,
          OreType.pearl,
          OreType.gold,
          OreType.pearl,
          OreType.pearl,
          OreType.turquoise,
          OreType.emerald,
          OreType.amethyst,
          OreType.obsidian,
        ],
      ],
      // y = 5 (Göğüs & Kanatlar)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.ruby,
          OreType.sapphire,
          OreType.emerald,
          OreType.rose,
          OreType.pearl,
          OreType.amber,
          OreType.pearl,
          OreType.rose,
          OreType.emerald,
          OreType.sapphire,
          OreType.ruby,
          OreType.obsidian,
        ],
      ],
      // y = 6 (Üst Göğüs)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.ruby,
          OreType.amethyst,
          OreType.turquoise,
          OreType.gold,
          OreType.pearl,
          OreType.ruby,
          OreType.pearl,
          OreType.gold,
          OreType.turquoise,
          OreType.amethyst,
          OreType.ruby,
          OreType.obsidian,
        ],
      ],
      // y = 7 (Gaga Altı & Yanaklar)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.amethyst,
          OreType.rose,
          OreType.pearl,
          OreType.pearl,
          OreType.amber,
          OreType.gold,
          OreType.amber,
          OreType.pearl,
          OreType.pearl,
          OreType.rose,
          OreType.amethyst,
          null,
        ],
      ],
      // y = 8 (Gözler & Gaga)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.pearl,
          OreType.obsidian,
          OreType.pearl,
          OreType.pearl,
          OreType.gold,
          OreType.pearl,
          OreType.pearl,
          OreType.obsidian,
          OreType.pearl,
          OreType.obsidian,
          null,
        ],
      ],
      // y = 9 (Göz Çevresi)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.obsidian,
          OreType.pearl,
          OreType.turquoise,
          OreType.pearl,
          OreType.amethyst,
          OreType.amber,
          OreType.amethyst,
          OreType.pearl,
          OreType.turquoise,
          OreType.pearl,
          OreType.obsidian,
          null,
        ],
      ],
      // y = 10 (Kaşlar)
      <List<OreType?>>[
        <OreType?>[
          null,
          OreType.ruby,
          OreType.amber,
          OreType.gold,
          OreType.emerald,
          OreType.sapphire,
          OreType.obsidian,
          OreType.sapphire,
          OreType.emerald,
          OreType.gold,
          OreType.amber,
          OreType.ruby,
          null,
        ],
      ],
      // y = 11 (Kulak Tutamları)
      <List<OreType?>>[
        <OreType?>[
          OreType.obsidian,
          OreType.ruby,
          OreType.rose,
          null,
          OreType.amethyst,
          OreType.sapphire,
          OreType.obsidian,
          OreType.sapphire,
          OreType.amethyst,
          null,
          OreType.rose,
          OreType.ruby,
          OreType.obsidian,
        ],
      ],
      // y = 12 (Kulak Uçları)
      <List<OreType?>>[
        <OreType?>[
          OreType.gold,
          OreType.obsidian,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          null,
          OreType.obsidian,
          OreType.gold,
        ],
      ],
    ],
  ),
];
