part of 'advanced_blueprints.dart';

final masterBlueprints = <Blueprint>[
  // Stage 6
  _sculpt('ruby_tram', 'Yakut Tramvay', [
    (6, 2, 0),
    ...List.filled(2, (7, 3, 0)),
    ...List.filled(7, (7, 3, 1)),
    (7, 2, 1),
    (7, 1, 1),
    (4, 2, 0),
    (1, 1, 0),
  ], _rubyTram),
  _sculpt('star_shuttle', 'Yıldız Mekiği', [
    ...List.filled(4, (7, 4, 3)),
    (6, 4, 3),
    (5, 4, 3),
    ...List.filled(9, (4, 4, 3)),
    ...List.filled(4, (3, 3, 3)),
    ...List.filled(2, (2, 2, 2)),
    (1, 1, 1),
    (0, 0, 0),
  ], _starShuttle),
  _sculpt('silk_balloon', 'İpek Balon', [
    ...List.filled(3, (3, 3, 0)),
    ...List.filled(2, (2, 2, 1)),
    (3, 3, 2),
    (4, 4, 3),
    (5, 5, 3),
    (6, 6, 4),
    ...List.filled(4, (7, 7, 4)),
    (6, 6, 4),
    (5, 5, 3),
    (4, 4, 3),
    (3, 3, 2),
    (2, 2, 2),
    (1, 1, 1),
  ], _silkBalloon),
  // Stage 7
  _sculpt('royal_lantern', 'Saray Feneri', [
    (5, 5, 1),
    (5, 5, 2),
    (4, 4, 1),
    ...List.filled(10, (4, 4, 2)),
    (5, 5, 2),
    (5, 5, 3),
    (4, 4, 3),
    (3, 3, 3),
    (2, 2, 2),
    (1, 1, 0),
    (0, 0, 0),
  ], _royalLantern),
  _sculpt('pendulum_clock', 'Sarkaçlı Saat', [
    (5, 4, 0),
    (5, 4, 0),
    ...List.filled(2, (4, 3, 1)),
    ...List.filled(5, (3, 3, 0)),
    ...List.filled(6, (4, 3, 0)),
    (5, 3, 0),
    (4, 3, 1),
    (3, 3, 1),
    (2, 2, 1),
    (1, 1, 0),
  ], _pendulumClock),
  _sculpt('gramophone', 'Gramofon', [
    ...List.filled(4, (5, 5, 1)),
    (4, 4, 1),
    (2, 2, 0),
    ...List.filled(2, (1, 1, 1)),
    (2, 2, 1),
    (3, 3, 2),
    (4, 4, 3),
    (5, 5, 3),
    (6, 6, 4),
    (6, 6, 4),
    (7, 7, 4),
  ], _gramophone),
  // Stage 8
  _sculpt('sun_pyramid', 'Güneş Piramidi', [
    ...List.filled(2, (7, 7, 0)),
    ...List.filled(2, (6, 6, 0)),
    ...List.filled(2, (5, 5, 0)),
    ...List.filled(2, (4, 4, 0)),
    ...List.filled(2, (3, 3, 0)),
    ...List.filled(3, (2, 2, 0)),
    (1, 1, 0),
  ], _sunPyramid),
  _sculpt('jade_totem', 'Yeşim Totem', [
    (5, 5, 2),
    ...List.filled(2, (4, 4, 1)),
    ...List.filled(3, (3, 3, 2)),
    ...List.filled(4, (4, 4, 2)),
    (6, 3, 2),
    (7, 3, 2),
    (6, 3, 2),
    ...List.filled(8, (4, 4, 2)),
    (3, 3, 2),
    (2, 2, 1),
    (1, 1, 1),
  ], _jadeTotem),
  _sculpt('marble_temple', 'Mermer Tapınak', [
    (6, 5, 0),
    (5, 5, 0),
    (5, 4, 0),
    ...List.filled(9, (4, 4, 0)),
    ...List.filled(2, (5, 4, 0)),
    (5, 3, 1),
    (5, 2, 1),
    (5, 1, 0),
    (5, 0, 0),
  ], _marbleTemple),
  // Stage 9
  _sculpt('penguin', 'Kutup Pengueni', [
    (6, 3, 1),
    (5, 5, 2),
    (5, 5, 3),
    ...List.filled(5, (7, 5, 3)),
    ...List.filled(3, (6, 5, 3)),
    ...List.filled(2, (5, 5, 3)),
    ...List.filled(6, (4, 4, 2)),
    (3, 3, 3),
    (2, 2, 2),
  ], _penguin),
  _sculpt('mushroom_hut', 'Mantar Ev', [
    (6, 6, 2),
    (5, 5, 3),
    ...List.filled(11, (4, 4, 3)),
    (6, 6, 4),
    (7, 7, 4),
    (7, 7, 4),
    ...List.filled(2, (6, 6, 4)),
    (5, 5, 3),
    (4, 4, 3),
    (3, 3, 2),
    (1, 1, 1),
  ], _mushroomHut),
  _sculpt('honey_hive', 'Altın Kovan', [
    (6, 6, 2),
    (6, 6, 3),
    (6, 6, 4),
    (6, 6, 4),
    (6, 6, 3),
    (6, 6, 4),
    (6, 6, 3),
    (6, 6, 4),
    (6, 6, 3),
    (6, 6, 4),
    (6, 6, 3),
    (6, 6, 4),
    (5, 5, 3),
    (5, 5, 4),
    (5, 5, 3),
    (4, 4, 3),
    (4, 4, 2),
    (3, 3, 3),
    (2, 2, 2),
    (1, 1, 1),
    (1, 1, 1),
    (1, 1, 1),
    (0, 0, 0),
  ], _honeyHive),
  // Stage 10
  _sculpt('titan_bot', 'Titan Robot', [
    ...List.filled(2, (7, 3, 0)),
    (6, 3, 1),
    (5, 3, 1),
    (4, 3, 1),
    (6, 3, 1),
    ...List.filled(5, (7, 3, 1)),
    (6, 3, 1),
    (3, 3, 1),
    ...List.filled(6, (5, 4, 2)),
    (4, 3, 2),
    (1, 1, 0),
    (0, 0, 0),
  ], _titanBot),
  _sculpt('observatory', 'Yıldız Gözlemevi', [
    (7, 7, 3),
    (6, 6, 3),
    ...List.filled(7, (5, 5, 3)),
    (6, 6, 2),
    (7, 7, 3),
    ...List.filled(3, (6, 6, 4)),
    (5, 5, 3),
    (4, 4, 3),
    (3, 3, 3),
    (2, 2, 2),
  ], _observatory),
  _sculpt('plasma_core', 'Plazma Reaktörü', [
    (7, 7, 2),
    (7, 7, 3),
    (6, 6, 3),
    (5, 5, 2),
    (4, 4, 3),
    ...List.filled(5, (3, 3, 3)),
    (4, 4, 3),
    (5, 5, 3),
    (6, 6, 3),
    (7, 7, 3),
    (7, 7, 2),
    (5, 5, 2),
    (3, 3, 1),
  ], _plasmaCore),
  // Stage 11
  _sculpt('wyrm_egg', 'Ejder Yumurtası', [
    (7, 7, 2),
    (6, 6, 2),
    (5, 5, 3),
    (6, 6, 4),
    ...List.filled(5, (7, 7, 4)),
    ...List.filled(3, (6, 6, 4)),
    ...List.filled(2, (5, 5, 3)),
    ...List.filled(2, (4, 4, 3)),
    (3, 3, 2),
    (2, 2, 1),
    (1, 1, 1),
  ], _wyrmEgg),
  _sculpt('high_crown', 'İmparator Tacı', [
    (7, 7, 3),
    (7, 7, 4),
    (6, 6, 4),
    (7, 7, 4),
    (7, 7, 3),
    (6, 6, 4),
    (5, 5, 3),
    (6, 6, 4),
    (7, 7, 4),
    (7, 7, 4),
    (7, 7, 4),
    (7, 7, 4),
    (7, 7, 4),
  ], _highCrown),
  _sculpt('world_tree', 'Dünya Ağacı', [
    (7, 7, 3),
    (6, 6, 3),
    (5, 5, 3),
    (4, 4, 3),
    ...List.filled(4, (3, 3, 2)),
    (4, 4, 3),
    (6, 6, 3),
    ...List.filled(4, (7, 7, 4)),
    ...List.filled(3, (6, 6, 3)),
    ...List.filled(2, (5, 5, 3)),
    (4, 4, 3),
    (3, 3, 3),
    (2, 2, 2),
    (1, 1, 1),
  ], _worldTree),
];

const _ruby = (OreType.ruby, BlockShape.cube, 0);
const _gold = (OreType.gold, BlockShape.cube, 0);
const _emerald = (OreType.emerald, BlockShape.cube, 0);
const _sapphire = (OreType.sapphire, BlockShape.cube, 0);
const _obsidian = (OreType.obsidian, BlockShape.cube, 0);
const _amethyst = (OreType.amethyst, BlockShape.cube, 0);
const _amber = (OreType.amber, BlockShape.cube, 0);
const _turquoise = (OreType.turquoise, BlockShape.cube, 0);
const _pearl = (OreType.pearl, BlockShape.cube, 0);
const _rose = (OreType.rose, BlockShape.cube, 0);
const _copper = (OreType.copper, BlockShape.cube, 0);
const _jade = (OreType.jade, BlockShape.cube, 0);
const _silver = (OreType.silver, BlockShape.cube, 0);
const _garnet = (OreType.garnet, BlockShape.cube, 0);
const _star = (OreType.gold, BlockShape.star, 0);
const _lamp = (OreType.amber, BlockShape.hexagon, 0);
const _glass = (OreType.turquoise, BlockShape.hexagon, 0);
const _gem = (OreType.ruby, BlockShape.crystal, 0);
const _steel = (OreType.silver, BlockShape.brick, 0);
const _rivet = (OreType.copper, BlockShape.hexagon, 0);
const _trim = (OreType.gold, BlockShape.brick, 0);
const _tile = (OreType.jade, BlockShape.hexagon, 0);

// Symmetric patterns use absolute distances a, b. Signed z distinguishes the front.
typedef _Pattern = Piece Function(int a, int y, int b, int z);

Blueprint _sculpt(
  String id,
  String title,
  List<_Course> levels,
  _Pattern pattern,
) {
  final (width, depth, cut) = levels.first;
  final cells = _shell(levels, (x, y, z) {
    final a = x.abs(), b = z.abs();
    if (y > 0) return pattern(a, y, b, z);
    // Compass inlay on the underside, visible from below.
    if (a + b == 0) return _star;
    if (a == width || b == depth || a + b == width + depth - cut) {
      return a * b == 0 ? _rivet : _steel;
    }
    if (a * b == 0) return a + b == 1 ? _glass : _trim;
    if (a == b) return a == 1 ? _lamp : _tile;
    if (a + b == 3) return _block(OreType.sapphire, BlockShape.hexagon);
    if (a + b == 4) return _block(OreType.amethyst, BlockShape.hexagon);
    return _obsidian;
  });
  if (id == 'high_crown') {
    for (final side in [-7, 7]) {
      for (var i = -1; i <= 1; i++) {
        final tip = i == 0 ? _gem : _gold;
        cells[(side, levels.length, i)] = tip;
        cells[(i, levels.length, side)] = tip;
      }
    }
  }
  return Blueprint(id, title, cells);
}

Piece _rubyTram(int a, int y, int b, int z) {
  if (y <= 2) return a >= 3 && a <= 5 && b == 3 ? _obsidian : _steel;
  if (y >= 10) {
    return y == 13
        ? _copper
        : y == 10
        ? _gold
        : _silver;
  }
  if (a == 7 && b == 1 && y == 4) return _lamp;
  if (a == 7 && b == 0 && y == 4) return _star;
  if (b == 3 && a == 0) return y == 9 ? _amber : _garnet;
  if (y >= 6 && y <= 8 && (a == 7 || a % 3 != 0)) return _sapphire;
  return y == 5 ? _pearl : _ruby;
}

Piece _starShuttle(int a, int y, int b, int z) {
  if (y <= 3 && a >= 5) {
    return y == 1
        ? _amber
        : a == 7
        ? _ruby
        : _silver;
  }
  if (y <= 2) return (a + b).isEven ? _turquoise : _sapphire;
  if (y >= 19) return y == 22 ? _gem : _ruby;
  if (z > 0 && y >= 12 && y <= 16 && a <= (17 - y) ~/ 2 + 1) {
    return a == 0 ? _glass : _sapphire;
  }
  if (y == 9 && z > 0 && a == 0) return _star;
  if (a >= 4 && b <= 1) return _garnet;
  return y == 5 || y == 11 ? _copper : _pearl;
}

Piece _silkBalloon(int a, int y, int b, int z) {
  if (y < 3) {
    return y == 2
        ? _gold
        : (a + b).isEven
        ? _copper
        : _garnet;
  }
  if (y < 5) return a + b == 3 ? _silver : _amber;
  if (y >= 17) return _gold;
  if (y == 10 || y == 11) return (a + b).isEven ? _pearl : _amber;
  if (y == 12 && a * b == 0) return _star;
  if (a * b == 0 || a == b) return _gold;
  if (a > b) return b <= 2 ? _turquoise : _sapphire;
  return a <= 2 ? _rose : _ruby;
}

Piece _royalLantern(int a, int y, int b, int z) {
  if (y == 19) return _block(OreType.gold, BlockShape.ring);
  if (y >= 13 || y <= 2) {
    return y == 13 || y == 1
        ? _gold
        : y.isEven
        ? _jade
        : _emerald;
  }
  if (a + b >= 6) return _garnet;
  if (y == 3 || y == 12 || y == 7) return _copper;
  if (a * b == 0) return y == 8 ? _gem : _gold;
  return y == 8 || y == 6 ? _pearl : _amber;
}

Piece _pendulumClock(int a, int y, int b, int z) {
  if (y >= 15 || y <= 2) return y == 15 || y == 2 ? _gold : _garnet;
  if (z == 3 && y >= 9) {
    final r = a * a + (y - 12) * (y - 12);
    if (r > 10) return _copper;
    if (r >= 8) return _gold;
    if (a == 0 && y >= 12 || y == 12 && a <= 2) return _obsidian;
    return _pearl;
  }
  if (z == 3 && a <= 1) {
    if (y == 4 || y == 5) return a == 0 ? _lamp : _gold;
    return a == 0 ? _amber : _sapphire;
  }
  if (a == 3 && b == 3) return _block(OreType.copper, BlockShape.cylinder);
  return y == 8 ? _silver : _garnet;
}

Piece _gramophone(int a, int y, int b, int z) {
  if (y < 4) {
    if (y == 2 && z == 5 && a == 0) return _star;
    return y == 2 ? _garnet : _copper;
  }
  if (y == 4) return a + b < 2 ? _ruby : _obsidian;
  if (y < 8) return _silver;
  if (y == 14) return a * b == 0 ? _gem : _gold;
  if (a * b == 0 || a == b) return _gold;
  return y < 11 ? _copper : _amber;
}

Piece _sunPyramid(int a, int y, int b, int z) {
  if (y >= 14) return y == 15 && a + b == 0 ? _star : _gold;
  if (a == b) return _copper;
  if (a <= 1 && z > 0) return a == 0 ? _ruby : _pearl;
  if (a * b == 0) return _turquoise;
  if (y % 4 == 0) return _jade;
  return y.isEven ? _gold : _amber;
}

Piece _jadeTotem(int a, int y, int b, int z) {
  if (y < 3) return y == 1 ? _garnet : _gold;
  if (a >= 5) {
    return a == 7
        ? _gem
        : y == 11
        ? _ruby
        : _amber;
  }
  if (y >= 21) return _turquoise;
  if (y == 6 || y == 13 || y == 20) return _copper;
  if (z >= 2) {
    final band = y % 7;
    if (band == 3 && a == 2) return _lamp;
    if (band == 3 && a == 1) return _obsidian;
    if (band == 4 && a <= 2) return _gold;
    if (band == 1 && a <= 1) return _ruby;
    if (a == 0) return _pearl;
  }
  return a + b >= 6 ? _emerald : _jade;
}

Piece _marbleTemple(int a, int y, int b, int z) {
  if (y < 3) return y == 1 ? _silver : _pearl;
  if (y >= 12) {
    if (y == 12 || y == 17) return _gold;
    if (a == 0 && z > 0 && y == 15) return _star;
    return a == 5 ? _pearl : _ruby;
  }
  if (a.isEven && b.isEven) {
    return y == 3 || y == 11
        ? _gold
        : _block(OreType.pearl, BlockShape.cylinder);
  }
  if (z == 4 && a <= 1 && y <= 8) return _copper;
  return y == 10 ? _turquoise : _sapphire;
}

Piece _penguin(int a, int y, int b, int z) {
  if (y <= 2 && z >= 1) return _amber;
  if (z > 0 && y >= 13) {
    if (y == 16 && a == 2) return _obsidian;
    if (y == 15 && a <= 1) return _amber;
    if (a <= 3 && y <= 17) return _pearl;
  }
  if (y == 11 || y == 12 || z > 2 && a == 2 && y >= 7 && y <= 10) {
    return y == 11 ? _rose : _ruby;
  }
  if (y < 11 && z >= 3 && a <= 3) return _pearl;
  return a >= 6 ? _sapphire : _obsidian;
}

Piece _mushroomHut(int a, int y, int b, int z) {
  if (y == 1) return _emerald;
  if (y >= 13) {
    if (y == 13) return _amber;
    if ((a + 2 * b) % 5 <= 1 && y % 4 < 2) return _pearl;
    return y == 14 ? _garnet : _ruby;
  }
  if (z == 4 && a <= 1 && y <= 7) return y == 4 && a == 1 ? _lamp : _copper;
  if (y >= 7 && y <= 9 && b <= 1) return y == 8 || b == 0 ? _gold : _turquoise;
  return y <= 2 || y == 11 ? _jade : _pearl;
}

Piece _honeyHive(int a, int y, int b, int z) {
  if (y >= 19) return y == 22 ? _gem : _jade;
  if (z > 0 && a * a + (y - 5) * (y - 5) <= 6) return _obsidian;
  if (y == 1 || y % 4 == 0) return _copper;
  if (y == 15 || y == 11) return _garnet;
  if ((a + b + y) % 3 == 0) return _lamp;
  return y.isEven ? _gold : _amber;
}

Piece _titanBot(int a, int y, int b, int z) {
  if (y <= 3) {
    return a <= 1
        ? _obsidian
        : y == 1
        ? _garnet
        : _ruby;
  }
  if (y >= 19) return y == 21 ? _gem : _silver;
  if (y >= 13) {
    if (z == 4 && (y == 16 || y == 17)) return a == 0 ? _obsidian : _turquoise;
    if (z == 4 && y == 14 && a <= 2) return _obsidian;
    return a >= 5 ? _ruby : _silver;
  }
  if (y == 12 || y == 5) return _obsidian;
  if (a >= 5) return y < 8 ? _garnet : _ruby;
  if (z == 3 && a + (y - 9).abs() <= 2) return a == 0 && y == 9 ? _star : _gold;
  return _sapphire;
}

Piece _observatory(int a, int y, int b, int z) {
  if (y < 2 || y == 9 || y == 10) return y == 9 ? _gold : _copper;
  if (y >= 11) {
    if (a <= 1 && z >= 0) return a == 0 ? _obsidian : _sapphire;
    return a * b == 0 ? _turquoise : _silver;
  }
  if (z == 5 && a <= 1 && y <= 5) return _garnet;
  if (y == 6 && (a + b).isOdd) return _lamp;
  return y == 3 || y == 7 ? _pearl : _sapphire;
}

Piece _plasmaCore(int a, int y, int b, int z) {
  if (y <= 2 || y >= 13) return y == 1 || y == 14 ? _silver : _obsidian;
  if (y == 4 || y == 10) return _gold;
  if (y <= 3 || y >= 11) return _amethyst;
  if (a * b == 0) {
    return y == 7 ? _block(OreType.turquoise, BlockShape.crystal) : _pearl;
  }
  if (a + b == 3) return _sapphire;
  return y == 7 ? _rose : _turquoise;
}

Piece _wyrmEgg(int a, int y, int b, int z) {
  if (y <= 2) return y == 1 ? _gold : _obsidian;
  if (y >= 17) return _ruby;
  if ((a + b + y) % 6 == 0) return _gold;
  if (a * b == 0 && y == 9) return _gem;
  if ((y + a) % 4 == 0) return _amethyst;
  return b.isEven ? _jade : _emerald;
}

Piece _highCrown(int a, int y, int b, int z) {
  if (y == 1 || y == 4 || y == 8) return _amber;
  if (y == 2 || y == 3) return a * b == 0 ? _ruby : _garnet;
  if (y <= 7) return a == b ? _gold : _garnet;
  if (y == 12 && a * b == 0) return _gold;
  if (y == 10 && a * b == 0) return _turquoise;
  return a == b || a * b == 0 ? _gold : _copper;
}

Piece _worldTree(int a, int y, int b, int z) {
  if (y <= 2) {
    return a == b
        ? _copper
        : y == 1
        ? _sapphire
        : _jade;
  }
  if (y <= 8) return a * b == 0 ? _garnet : _copper;
  if (y >= 21) return a + b == 0 ? _star : _gold;
  if ((a + b * 2 + y) % 11 == 0) return _ruby;
  if ((a + y) % 7 == 0) return _amber;
  if (a * b == 0 && y < 13) return _copper;
  return y.isEven ? _emerald : _jade;
}
