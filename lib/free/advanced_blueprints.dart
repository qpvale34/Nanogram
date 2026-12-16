import '../models/nonogram_puzzle.dart';
import 'free_model.dart';

part 'master_blueprints.dart';

// Horizontal half-width, half-depth, corner cut. Each course has a convex
// footprint. Keep the outside rim plus exposed decks and the whole underside.
// This leaves no interior slots a player would have to tap through a wall.
typedef _Course = (int, int, int);
typedef _Finish = Piece Function(int x, int y, int z);

bool _inside(_Course course, int x, int z) {
  final (w, d, cut) = course;
  return x.abs() <= w && z.abs() <= d && x.abs() + z.abs() <= w + d - cut;
}

Map<Cell, Piece> _shell(List<_Course> levels, _Finish finish) {
  final out = <Cell, Piece>{};
  for (var y = 0; y < levels.length; y++) {
    final (w, d, cut) = levels[y];
    for (var z = -d; z <= d; z++) {
      for (var x = -w; x <= w; x++) {
        if (!_inside(levels[y], x, z)) continue;
        final edge =
            x.abs() == w || z.abs() == d || x.abs() + z.abs() == w + d - cut;
        if (y == 0 ||
            edge ||
            !levels.skip(y + 1).any((level) => _inside(level, x, z))) {
          out[(x, y, z)] = finish(x, y, z);
        }
      }
    }
  }
  return out;
}

Piece _block(OreType ore, [BlockShape shape = BlockShape.cube, int yaw = 0]) =>
    (ore, shape, yaw);

Blueprint _chest() {
  final cells = _shell(
    [...List.filled(6, (4, 4, 0)), (4, 3, 0), (4, 2, 0), (4, 1, 0)],
    (x, y, z) {
      final a = x.abs();
      if (z == 4 && a <= 1 && y >= 2 && y <= 4) {
        if (x == 0 && y == 3) return _block(OreType.jade, BlockShape.crystal);
        if (x == 0 && y == 2) return _block(OreType.obsidian);
        return _block(OreType.gold);
      }
      if (y == 0) {
        return _block(a == 4 || z.abs() == 4 ? OreType.gold : OreType.obsidian);
      }
      if (y == 1 && a == 4 && z.abs() == 4) {
        return _block(OreType.gold, BlockShape.column);
      }
      if (y == 1 && x == 0 && z.abs() == 4) {
        return _block(OreType.ruby, BlockShape.hexagon);
      }
      if (y == 3 && z == -4 && a == 2) {
        return _block(OreType.gold, BlockShape.star);
      }
      if (y == 8 && x == 0) return _block(OreType.jade, BlockShape.dome);
      if (y == 8 && a == 2 && z == 0) {
        return _block(OreType.turquoise, BlockShape.crystal);
      }
      if (y == 4) return _block(OreType.obsidian, BlockShape.brick);
      if (a == 3) {
        return _block(
          OreType.gold,
          y == 1 || y == 5 ? BlockShape.hexagon : BlockShape.cube,
        );
      }
      if (a == 4 && z == 0 && y == 3) {
        return _block(OreType.gold, BlockShape.ring, 1);
      }
      if (y >= 5 && y <= 7 && z.abs() == 9 - y) {
        return _block(OreType.copper, BlockShape.wedge, z > 0 ? 1 : 3);
      }
      if (a == 4 && z.abs() == 4) {
        return _block(OreType.jade, BlockShape.hexagon);
      }
      return _block(y == 8 ? OreType.ruby : OreType.copper);
    },
  );
  return Blueprint('treasure_vault', 'Korsan Sandığı', cells);
}

Blueprint _conservatory() {
  final cells = _shell(
    [...List.filled(6, (4, 4, 0)), (3, 4, 0), (2, 4, 0), (1, 4, 0), (0, 4, 0)],
    (x, y, z) {
      final a = x.abs(), b = z.abs();
      if (y == 0) {
        return _block((x + z).isEven ? OreType.jade : OreType.obsidian);
      }
      if (y == 9) {
        return _block(b == 4 ? OreType.gold : OreType.jade, BlockShape.dome);
      }
      if (y >= 5) {
        if (a == 9 - y) {
          return _block(
            z.isEven ? OreType.jade : OreType.turquoise,
            BlockShape.wedge,
            x < 0 ? 0 : 2,
          );
        }
        return _block(a == 0 ? OreType.gold : OreType.turquoise);
      }
      if (z == 4 && a <= 1) {
        if (y == 3 && a == 0) return _block(OreType.amber, BlockShape.crystal);
        return _block(
          a == 1 ? OreType.copper : OreType.jade,
          a == 1 ? BlockShape.column : BlockShape.cube,
        );
      }
      if (y == 1 && a == 4 && b == 4) return _block(OreType.gold);
      if (y == 1) return _block(OreType.copper, BlockShape.brick);
      if (y == 4 && x == 0 && z == -4) {
        return _block(OreType.gold, BlockShape.star);
      }
      if (y == 2 && a == 4 && b == 0) {
        return _block(OreType.emerald, BlockShape.crystal);
      }
      if (a == 4 && b == 4) return _block(OreType.gold, BlockShape.hexagon);
      if ((x + z).isEven) return _block(OreType.jade);
      return _block(y == 3 ? OreType.turquoise : OreType.sapphire);
    },
  );
  return Blueprint('jade_house', 'Yeşim Serası', cells);
}

Blueprint _diver() {
  final cells = _shell(
    [
      (4, 4, 2),
      (4, 4, 2),
      (3, 3, 2),
      ...List.filled(8, (4, 4, 2)),
      (4, 4, 3),
      (3, 3, 2),
      (2, 2, 1),
    ],
    (x, y, z) {
      final a = x.abs(), b = z.abs();
      if (y == 0) return _block(a + b >= 5 ? OreType.gold : OreType.obsidian);
      if (y == 1) {
        return _block(
          (x + z).isEven ? OreType.copper : OreType.gold,
          BlockShape.hexagon,
        );
      }
      if (y == 2) return _block(OreType.obsidian, BlockShape.brick);
      if (y == 3 && (a == 4 || b == 4)) {
        return _block(OreType.copper, BlockShape.hexagon);
      }
      if (y == 4 && x == 0 && z == -4) return _block(OreType.ruby);
      if (y == 10 && a == 4 && z == 0) {
        return _block(OreType.amber, BlockShape.crystal);
      }
      if (y == 12 && x == 0 && z == -3) {
        return _block(OreType.gold, BlockShape.dome);
      }
      if (y == 9 && a == 0 && z == 4) {
        return _block(OreType.gold, BlockShape.star);
      }
      final h = (y - 6).abs();
      if (z == 4 && y >= 3 && h <= 2) {
        if (a == 2 && h == 2) return _block(OreType.copper);
        if (a == 2 || h == 2) return _block(OreType.gold);
        if (a == 0 || h == 0) return _block(OreType.jade);
        return _block(OreType.turquoise);
      }
      if (a == 4 && b <= 1 && h <= 1) {
        if (b == 0 && h == 0) {
          return _block(OreType.sapphire, BlockShape.crystal);
        }
        return _block(OreType.gold, BlockShape.hexagon);
      }
      if (z == -4 && a == 1 && y >= 3 && y <= 7) {
        return _block(OreType.jade, BlockShape.cylinder);
      }
      if (y == 13 && a == 0 && b == 0) {
        return _block(OreType.ruby, BlockShape.dome);
      }
      if (y == 12 && z == 3 && x == 0) {
        return _block(OreType.gold, BlockShape.ring);
      }
      return _block(y == 11 ? OreType.gold : OreType.copper);
    },
  );
  return Blueprint('diving_helmet', 'Dalgıç Miğferi', cells);
}

Blueprint _liner() {
  final cells = _shell(
    [
      (4, 3, 1),
      (5, 4, 2),
      ...List.filled(5, (5, 4, 2)),
      ...List.filled(4, (4, 3, 1)),
      (3, 2, 1),
      (3, 2, 1),
    ],
    (x, y, z) {
      final a = x.abs(), b = z.abs();
      if (y == 0) return _block(OreType.obsidian);
      if (y <= 2) return _block(OreType.garnet);
      if (y == 4 || y == 5) {
        return _block(y == 4 ? OreType.sapphire : OreType.silver);
      }
      if (y == 3 && a == 5 && z == 0) {
        return _block(OreType.gold, BlockShape.hexagon);
      }
      if (y == 3) {
        if (x.isEven && b == 4) return _block(OreType.gold, BlockShape.ring);
        return _block(OreType.sapphire);
      }
      if (y == 6) return _block(OreType.copper, BlockShape.brick);
      if ((y == 8 || y == 9) && b == 3 && a <= 2) {
        return _block(x.isEven ? OreType.turquoise : OreType.jade);
      }
      if (y == 10) return _block(OreType.silver, BlockShape.brick);
      if (y == 11) return _block(a == 3 ? OreType.gold : OreType.sapphire);
      if (y == 12) return _block(a + b == 4 ? OreType.silver : OreType.pearl);
      if (a == 4 && z == 0) return _block(OreType.ruby, BlockShape.star, 1);
      return _block(OreType.pearl);
    },
  );
  for (final x in [-2, 1]) {
    cells.remove((x, 12, 0));
    cells[(x, 13, 0)] = _block(OreType.garnet, BlockShape.hexagon);
    cells[(x, 14, 0)] = _block(OreType.obsidian, BlockShape.cylinder);
  }
  for (final z in [-2, 2]) {
    cells[(0, 13, z)] = _block(OreType.gold, BlockShape.dome);
  }
  return Blueprint('ocean_liner', 'Çift Bacalı Vapur', cells);
}

Blueprint _owl() {
  final cells = _shell(
    [
      (4, 4, 2),
      (4, 4, 3),
      (4, 4, 2),
      ...List.filled(4, (5, 4, 2)),
      (4, 4, 2),
      ...List.filled(4, (5, 4, 1)),
      (4, 3, 1),
    ],
    (x, y, z) {
      final a = x.abs();
      if (y == 0) return _block(OreType.jade);
      if (y == 1) {
        return _block(
          z >= 3 ? OreType.gold : OreType.copper,
          BlockShape.hexagon,
        );
      }
      if (y >= 8 && z == 4) {
        final r = (a - 2).abs() + (y - 9).abs();
        if (a == 0 && y == 8) return _block(OreType.amber, BlockShape.pyramid);
        if (r == 0) return _block(OreType.obsidian);
        if (r == 1) return _block(OreType.gold);
        if (y == 11) {
          return _block(OreType.garnet, BlockShape.wedge, x < 0 ? 2 : 0);
        }
        return _block(OreType.pearl);
      }
      if (y <= 7 && z == 4 && a <= 2) {
        return _block((x + y).isEven ? OreType.pearl : OreType.silver);
      }
      if (y == 2 && a == 3 && z == 3) {
        return _block(OreType.amber, BlockShape.hexagon);
      }
      if (y == 9 && x == 0 && z == -4) {
        return _block(OreType.jade, BlockShape.star);
      }
      if (y == 7) {
        return _block(
          z == 4 ? OreType.turquoise : OreType.gold,
          BlockShape.crystal,
        );
      }
      if (y >= 3 && y <= 6 && a >= 4) {
        return _block(
          (z + y).isEven ? OreType.garnet : OreType.copper,
          BlockShape.hexagon,
        );
      }
      if (y == 12) return _block(OreType.copper, BlockShape.brick);
      return _block(y.isEven ? OreType.copper : OreType.garnet);
    },
  );
  for (final sign in [-1, 1]) {
    cells[(4 * sign, 13, 1)] = _block(OreType.garnet, BlockShape.pyramid);
    cells.remove((3 * sign, 12, 1));
    cells[(3 * sign, 13, 1)] = _block(
      OreType.amber,
      BlockShape.wedge,
      sign < 0 ? 2 : 0,
    );
  }
  return Blueprint('night_guardian', 'Gece Baykuşu', cells);
}

Blueprint _palace() {
  final cells = _shell(
    [
      (5, 5, 0),
      (5, 5, 0),
      ...List.filled(7, (4, 4, 1)),
      (4, 4, 2),
      (3, 3, 1),
      (3, 3, 2),
      (3, 3, 2),
      (2, 2, 1),
      (1, 1, 0),
      (0, 0, 0),
    ],
    (x, y, z) {
      final a = x.abs(), b = z.abs();
      if (y == 0) {
        return _block((x + z).isEven ? OreType.silver : OreType.obsidian);
      }
      if (y == 1) return _block(OreType.garnet, BlockShape.brick);
      if (y == 15) return _block(OreType.gold, BlockShape.crystal);
      if (y == 14) return _block(OreType.gold, BlockShape.dome);
      if (y >= 10) {
        if (y == 10) return _block(OreType.gold);
        if (a == 0 || b == 0) return _block(OreType.jade, BlockShape.hexagon);
        return _block(y == 13 ? OreType.turquoise : OreType.sapphire);
      }
      if (y == 9) return _block(OreType.gold, BlockShape.brick);
      if (y == 8) return _block(OreType.garnet);
      if (y == 7) {
        return _block(
          (x + z).isEven ? OreType.gold : OreType.silver,
          BlockShape.hexagon,
        );
      }
      if (z == 4 && a <= 1) {
        if (y == 6 && a == 0) return _block(OreType.ruby, BlockShape.star);
        if (y >= 5) return _block(OreType.gold);
        return _block(a == 0 ? OreType.obsidian : OreType.copper);
      }
      if (y >= 3 && y <= 5 && (a == 2 || b == 2)) {
        return _block(OreType.turquoise);
      }
      if (y == 6 && a == 4 && z == 0) {
        return _block(OreType.amber, BlockShape.crystal);
      }
      if (y == 6) return _block(OreType.jade);
      return _block(OreType.pearl);
    },
  );
  for (final x in [-5, 5]) {
    for (final z in [-5, 5]) {
      for (var y = 2; y <= 11; y++) {
        cells[(x, y, z)] = y == 11
            ? _block(OreType.gold, BlockShape.dome)
            : y == 2 || y == 7
            ? _block(OreType.jade, BlockShape.hexagon)
            : _block(OreType.silver, BlockShape.column);
      }
    }
  }
  return Blueprint('azure_dome', 'Gök Kubbe Sarayı', cells);
}

final advancedBlueprints = [
  _chest(),
  _conservatory(),
  _diver(),
  _liner(),
  _owl(),
  _palace(),
];
