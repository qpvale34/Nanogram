import 'advanced_blueprints.dart';
import 'free_model.dart';
import '../models/nonogram_puzzle.dart';

final List<Blueprint> blueprints = [
  _buildHouse(),
  _buildLighthouse(),
  _buildWindmill(),
  _buildCastle(),
  _buildPagoda(),
  _buildVikingShip(),
  _buildRocketLaunchpad(),
  _buildClockTower(),
  _buildTieredPalace(),
  ...advancedBlueprints,
  ...masterBlueprints,
];

Blueprint _buildHouse() {
  final cells = <Cell, Piece>{};

  // Floor (7x7) + front porch step
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      cells[(x, 0, z)] = (OreType.obsidian, BlockShape.cube, 0);
    }
  }
  for (var x = -1; x <= 1; x++) {
    cells[(x, 0, 4)] = (OreType.amber, BlockShape.brick, 0);
  }

  // Walls (y = 1..3)
  for (var y = 1; y <= 3; y++) {
    for (var x = -3; x <= 3; x++) {
      for (var z = -3; z <= 3; z++) {
        if (x.abs() != 3 && z.abs() != 3) continue;
        final isCorner = x.abs() == 3 && z.abs() == 3;
        if (isCorner) {
          cells[(x, y, z)] = (OreType.amber, BlockShape.cube, 0);
        } else {
          cells[(x, y, z)] = (OreType.pearl, BlockShape.cube, 0);
        }
      }
    }
  }

  // Front door & windows (z = 3)
  cells[(0, 1, 3)] = (OreType.amber, BlockShape.cube, 0);
  cells[(0, 2, 3)] = (OreType.gold, BlockShape.ring, 0);
  cells[(-2, 2, 3)] = (OreType.turquoise, BlockShape.ring, 0);
  cells[(2, 2, 3)] = (OreType.turquoise, BlockShape.ring, 0);

  // Back window (z = -3)
  cells[(0, 2, -3)] = (OreType.turquoise, BlockShape.ring, 2);

  // Side windows (x = +/-3)
  cells[(-3, 2, 0)] = (OreType.turquoise, BlockShape.ring, 3);
  cells[(3, 2, 0)] = (OreType.turquoise, BlockShape.ring, 1);

  // Sloped gable roof (y = 4..6)
  for (var z = -3; z <= 3; z++) {
    cells[(-3, 4, z)] = (OreType.ruby, BlockShape.wedge, 0);
    cells[(3, 4, z)] = (OreType.ruby, BlockShape.wedge, 2);
    cells[(-2, 5, z)] = (OreType.ruby, BlockShape.wedge, 0);
    cells[(2, 5, z)] = (OreType.ruby, BlockShape.wedge, 2);
    cells[(-1, 6, z)] = (OreType.ruby, BlockShape.wedge, 0);
    cells[(1, 6, z)] = (OreType.ruby, BlockShape.wedge, 2);
    cells[(0, 6, z)] = (OreType.ruby, BlockShape.cube, 0);
  }

  // Gable wall fills (z = +/-3)
  for (var z in [-3, 3]) {
    for (var x = -2; x <= 2; x++) {
      cells[(x, 4, z)] = (OreType.pearl, BlockShape.cube, 0);
    }
    for (var x = -1; x <= 1; x++) {
      cells[(x, 5, z)] = (OreType.pearl, BlockShape.cube, 0);
    }
  }

  // Chimney
  cells[(2, 6, -1)] = (OreType.obsidian, BlockShape.cylinder, 0);
  cells[(2, 7, -1)] = (OreType.pearl, BlockShape.cylinder, 0);

  return Blueprint('house', 'Beşik Çatılı Ev', cells);
}

Blueprint _buildCastle() {
  final cells = <Cell, Piece>{};

  // Floor (7x7)
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      cells[(x, 0, z)] = (OreType.obsidian, BlockShape.cube, 0);
    }
  }

  // Curtain walls (y = 1..3)
  for (var y = 1; y <= 3; y++) {
    for (var x = -3; x <= 3; x++) {
      for (var z = -3; z <= 3; z++) {
        if (x.abs() != 3 && z.abs() != 3) continue;
        cells[(x, y, z)] = (OreType.pearl, BlockShape.cube, 0);
      }
    }
  }

  // Front gate & arrow slits
  cells[(0, 1, 3)] = (OreType.amber, BlockShape.cube, 0);
  cells[(0, 2, 3)] = (OreType.gold, BlockShape.ring, 0);
  cells[(0, 2, -3)] = (OreType.sapphire, BlockShape.ring, 2);
  cells[(-3, 2, 0)] = (OreType.sapphire, BlockShape.ring, 3);
  cells[(3, 2, 0)] = (OreType.sapphire, BlockShape.ring, 1);

  // Battlements (y = 4)
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      if (x.abs() != 3 && z.abs() != 3) continue;
      if ((x + z).isEven) {
        cells[(x, 4, z)] = (OreType.pearl, BlockShape.brick, 0);
      }
    }
  }

  // 4 Corner towers
  for (var x in [-3, 3]) {
    for (var z in [-3, 3]) {
      cells[(x, 4, z)] = (OreType.obsidian, BlockShape.cylinder, 0);
      cells[(x, 5, z)] = (OreType.sapphire, BlockShape.pyramid, 0);
    }
  }
  cells[(0, 4, 3)] = (OreType.gold, BlockShape.star, 0);

  return Blueprint('castle', 'Taş Kale', cells);
}

Blueprint _buildLighthouse() {
  final cells = <Cell, Piece>{};

  // Base (5x5)
  for (var x = -2; x <= 2; x++) {
    for (var z = -2; z <= 2; z++) {
      cells[(x, 0, z)] = (OreType.obsidian, BlockShape.cube, 0);
    }
  }

  // Tower (y = 1..6, 3x3 perimeter)
  for (var y = 1; y <= 6; y++) {
    final ore = y.isOdd ? OreType.pearl : OreType.ruby;
    for (var x = -1; x <= 1; x++) {
      for (var z = -1; z <= 1; z++) {
        if (x == 0 && z == 0) continue;
        cells[(x, y, z)] = (ore, BlockShape.cube, 0);
      }
    }
  }

  // Door & windows
  cells[(0, 1, 1)] = (OreType.amber, BlockShape.brick, 0);
  cells[(0, 3, 1)] = (OreType.turquoise, BlockShape.ring, 0);
  cells[(0, 5, -1)] = (OreType.turquoise, BlockShape.ring, 2);
  cells[(-1, 4, 0)] = (OreType.turquoise, BlockShape.ring, 3);
  cells[(1, 4, 0)] = (OreType.turquoise, BlockShape.ring, 1);

  // Gallery deck (y = 7, hollow center so it is orthographically reachable)
  for (var x = -1; x <= 1; x++) {
    for (var z = -1; z <= 1; z++) {
      if (x == 0 && z == 0) continue;
      cells[(x, 7, z)] = (OreType.obsidian, BlockShape.brick, 0);
    }
  }

  // Lantern room (y = 8, open front/back for reachability) & roof (y = 9..10)
  cells[(0, 8, 0)] = (OreType.gold, BlockShape.cylinder, 0);
  cells[(1, 8, 0)] = (OreType.turquoise, BlockShape.ring, 1);
  cells[(-1, 8, 0)] = (OreType.turquoise, BlockShape.ring, 3);
  cells[(0, 9, 0)] = (OreType.ruby, BlockShape.pyramid, 0);
  cells[(0, 10, 0)] = (OreType.gold, BlockShape.star, 0);

  return Blueprint('lighthouse', 'Kıyı Feneri', cells);
}

Blueprint _buildPagoda() {
  final cells = <Cell, Piece>{};

  // Base (7x7)
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      cells[(x, 0, z)] = (OreType.obsidian, BlockShape.cube, 0);
    }
  }

  // Tier 1 walls (y = 1..2, 5x5 perimeter)
  for (var y = 1; y <= 2; y++) {
    for (var x = -2; x <= 2; x++) {
      for (var z = -2; z <= 2; z++) {
        if (x.abs() != 2 && z.abs() != 2) continue;
        cells[(x, y, z)] = (OreType.ruby, BlockShape.cube, 0);
      }
    }
  }
  cells[(0, 1, 2)] = (OreType.gold, BlockShape.ring, 0);
  cells[(0, 2, -2)] = (OreType.amber, BlockShape.brick, 0);
  cells[(-2, 2, 0)] = (OreType.amber, BlockShape.brick, 0);
  cells[(2, 2, 0)] = (OreType.amber, BlockShape.brick, 0);

  // Tier 1 eaves (y = 3, 7x7 perimeter)
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      if (x.abs() != 3 && z.abs() != 3) continue;
      final yaw = x == -3
          ? 0
          : x == 3
          ? 2
          : z == -3
          ? 3
          : 1;
      cells[(x, 3, z)] = (OreType.emerald, BlockShape.wedge, yaw);
    }
  }

  // Tier 2 walls (y = 4..5, 3x3 perimeter)
  for (var y = 4; y <= 5; y++) {
    for (var x = -1; x <= 1; x++) {
      for (var z = -1; z <= 1; z++) {
        if (x == 0 && z == 0) continue;
        cells[(x, y, z)] = (OreType.pearl, BlockShape.cube, 0);
      }
    }
  }

  // Tier 2 eaves (y = 6, 5x5 perimeter)
  for (var x = -2; x <= 2; x++) {
    for (var z = -2; z <= 2; z++) {
      if (x.abs() != 2 && z.abs() != 2) continue;
      final yaw = x == -2
          ? 0
          : x == 2
          ? 2
          : z == -2
          ? 3
          : 1;
      cells[(x, 6, z)] = (OreType.emerald, BlockShape.wedge, yaw);
    }
  }

  // Top spire
  cells[(0, 7, 0)] = (OreType.emerald, BlockShape.pyramid, 0);
  cells[(0, 8, 0)] = (OreType.gold, BlockShape.star, 0);

  return Blueprint('pagoda', 'Yeşim Pagoda', cells);
}

Blueprint _buildWindmill() {
  final cells = <Cell, Piece>{};

  // Grass base (5x5)
  for (var x = -2; x <= 2; x++) {
    for (var z = -2; z <= 2; z++) {
      cells[(x, 0, z)] = (OreType.emerald, BlockShape.cube, 0);
    }
  }

  // Tower (y = 1..5, 3x3 perimeter)
  for (var y = 1; y <= 5; y++) {
    final ore = y.isOdd ? OreType.amber : OreType.pearl;
    for (var x = -1; x <= 1; x++) {
      for (var z = -1; z <= 1; z++) {
        if (x == 0 && z == 0) continue;
        if (x == 0 && z == 1 && y >= 2 && y <= 5) continue;
        cells[(x, y, z)] = (ore, BlockShape.cube, 0);
      }
    }
  }

  // Door & windows
  cells[(0, 1, 1)] = (OreType.obsidian, BlockShape.brick, 0);
  cells[(0, 3, -1)] = (OreType.turquoise, BlockShape.ring, 2);
  cells[(-1, 3, 0)] = (OreType.turquoise, BlockShape.ring, 3);
  cells[(1, 3, 0)] = (OreType.turquoise, BlockShape.ring, 1);

  // Cap (y = 6)
  cells[(0, 6, 0)] = (OreType.ruby, BlockShape.pyramid, 0);
  cells[(-1, 6, 0)] = (OreType.ruby, BlockShape.wedge, 0);
  cells[(1, 6, 0)] = (OreType.ruby, BlockShape.wedge, 2);
  cells[(0, 6, -1)] = (OreType.ruby, BlockShape.wedge, 3);
  cells[(0, 6, 1)] = (OreType.ruby, BlockShape.wedge, 1);

  // Windmill hub & 4 blades at z = 2
  cells[(0, 4, 2)] = (OreType.gold, BlockShape.star, 0);
  cells[(0, 5, 2)] = (OreType.pearl, BlockShape.brick, 0);
  cells[(0, 6, 2)] = (OreType.pearl, BlockShape.brick, 0);
  cells[(0, 3, 2)] = (OreType.pearl, BlockShape.brick, 0);
  cells[(0, 2, 2)] = (OreType.pearl, BlockShape.brick, 0);
  cells[(-1, 4, 2)] = (OreType.pearl, BlockShape.brick, 0);
  cells[(-2, 4, 2)] = (OreType.pearl, BlockShape.brick, 0);
  cells[(1, 4, 2)] = (OreType.pearl, BlockShape.brick, 0);
  cells[(2, 4, 2)] = (OreType.pearl, BlockShape.brick, 0);

  return Blueprint('windmill', 'Çayır Yel Değirmeni', cells);
}

Blueprint _buildVikingShip() {
  final cells = <Cell, Piece>{};

  // Water base (y = 0)
  for (var z = -4; z <= 4; z++) {
    final halfW = z.abs() == 4 ? 1 : 2;
    for (var x = -halfW; x <= halfW; x++) {
      if (z == 1 && x.abs() <= 1) continue;
      cells[(x, 0, z)] = (OreType.sapphire, BlockShape.cube, 0);
    }
  }

  // Hull deck & keel (y = 1)
  for (var z = -3; z <= 3; z++) {
    final halfW = z.abs() == 3 ? 1 : 2;
    for (var x = -halfW; x <= halfW; x++) {
      if (x == 0 && z == 0) continue;
      cells[(x, 1, z)] = (OreType.amber, BlockShape.cube, 0);
    }
  }
  cells[(0, 1, 4)] = (OreType.amber, BlockShape.wedge, 3);
  cells[(0, 1, -4)] = (OreType.amber, BlockShape.wedge, 1);

  // Gunwales & shields (y = 2)
  for (var z = -2; z <= 2; z++) {
    final isShield = z.abs() <= 1;
    cells[(-2, 2, z)] = isShield
        ? (OreType.ruby, BlockShape.ring, 3)
        : (OreType.obsidian, BlockShape.brick, 0);
    cells[(2, 2, z)] = isShield
        ? (OreType.gold, BlockShape.ring, 1)
        : (OreType.obsidian, BlockShape.brick, 0);
  }
  cells[(-1, 2, 3)] = (OreType.amber, BlockShape.brick, 0);
  cells[(1, 2, 3)] = (OreType.amber, BlockShape.brick, 0);
  cells[(-1, 2, -3)] = (OreType.amber, BlockShape.brick, 0);
  cells[(1, 2, -3)] = (OreType.amber, BlockShape.brick, 0);

  // Dragon prow & sternpost
  cells[(0, 2, 4)] = (OreType.amber, BlockShape.cube, 0);
  cells[(0, 3, 4)] = (OreType.gold, BlockShape.wedge, 3);
  cells[(0, 4, 4)] = (OreType.ruby, BlockShape.star, 0);
  cells[(0, 2, -4)] = (OreType.amber, BlockShape.cube, 0);
  cells[(0, 3, -4)] = (OreType.gold, BlockShape.wedge, 1);

  // Mast & yardarm
  for (var y = 3; y <= 8; y++) {
    cells[(0, y, 0)] = (OreType.obsidian, BlockShape.cylinder, 0);
  }
  cells[(0, 9, 0)] = (OreType.gold, BlockShape.pyramid, 0);
  for (var x = -2; x <= 2; x++) {
    cells[(x, 8, 1)] = (OreType.amber, BlockShape.brick, 0);
  }

  // Square striped sail (z = 1)
  for (var y = 5; y <= 7; y++) {
    for (var x = -2; x <= 2; x++) {
      final ore = (x + y).isEven ? OreType.pearl : OreType.ruby;
      cells[(x, y, 1)] = (ore, BlockShape.cube, 0);
    }
  }

  return Blueprint('viking_ship', 'Viking Gemisi', cells);
}

Blueprint _buildRocketLaunchpad() {
  final cells = <Cell, Piece>{};

  // Launchpad platform (y = 0)
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      final isBorder = x.abs() == 3 || z.abs() == 3;
      cells[(x, 0, z)] = isBorder
          ? (OreType.amber, BlockShape.brick, 0)
          : (OreType.obsidian, BlockShape.cube, 0);
    }
  }

  // Exhaust deflectors / clamps (y = 1)
  for (final sx in [-2, 2]) {
    for (final sz in [-2, 2]) {
      cells[(sx, 1, sz)] = (OreType.gold, BlockShape.wedge, sx < 0 ? 0 : 2);
    }
  }

  // Umbilical gantry tower (x = -3, z = -3..-2, y = 1..8)
  for (var y = 1; y <= 8; y++) {
    cells[(-3, y, -3)] = (OreType.obsidian, BlockShape.cube, 0);
    cells[(-3, y, -2)] = (OreType.amber, BlockShape.brick, 0);
  }
  cells[(-2, 6, -2)] = (OreType.gold, BlockShape.ring, 0);

  // Rocket nozzles (y = 1)
  cells[(-1, 1, 0)] = (OreType.obsidian, BlockShape.cylinder, 0);
  cells[(1, 1, 0)] = (OreType.obsidian, BlockShape.cylinder, 0);
  cells[(0, 1, -1)] = (OreType.obsidian, BlockShape.cylinder, 0);
  cells[(0, 1, 1)] = (OreType.obsidian, BlockShape.cylinder, 0);

  // Rocket lower stage (y = 2..5, hollow 3x3 ring)
  for (var y = 2; y <= 5; y++) {
    for (var x = -1; x <= 1; x++) {
      for (var z = -1; z <= 1; z++) {
        if (x == 0 && z == 0) continue;
        final isCorner = x.abs() == 1 && z.abs() == 1;
        final ore = y == 4 ? OreType.ruby : OreType.pearl;
        cells[(x, y, z)] = isCorner
            ? (ore, BlockShape.cylinder, 0)
            : (ore, BlockShape.cube, 0);
      }
    }
  }

  // Sweep the four fins into the lower hull.
  for (final x in [-2, 2]) {
    for (final z in [-1, 1]) {
      cells[(x, 2, z)] = (OreType.ruby, BlockShape.cube, 0);
      cells[(x, 3, z)] = (OreType.ruby, BlockShape.wedge, x < 0 ? 0 : 2);
    }
  }

  // Upper stage & nosecone (y = 6..10)
  for (var y = 6; y <= 8; y++) {
    cells[(0, y, 0)] = (OreType.pearl, BlockShape.cylinder, 0);
  }
  cells[(0, 9, 0)] = (OreType.ruby, BlockShape.cylinder, 0);
  cells[(0, 10, 0)] = (OreType.gold, BlockShape.pyramid, 0);

  return Blueprint('rocket_launchpad', 'Fırlatma Rampalı Roket', cells);
}

Blueprint _buildClockTower() {
  final cells = <Cell, Piece>{};

  // Base plinth (y = 0)
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      final isEdge = x.abs() == 3 || z.abs() == 3;
      cells[(x, 0, z)] = isEdge
          ? (OreType.amber, BlockShape.brick, 0)
          : (OreType.obsidian, BlockShape.cube, 0);
    }
  }

  // Lower stone shaft (y = 1..5, hollow 5x5 perimeter)
  for (var y = 1; y <= 5; y++) {
    for (var x = -2; x <= 2; x++) {
      for (var z = -2; z <= 2; z++) {
        if (x.abs() != 2 && z.abs() != 2) continue;
        final isCorner = x.abs() == 2 && z.abs() == 2;
        cells[(x, y, z)] = isCorner
            ? (OreType.amber, BlockShape.cube, 0)
            : (OreType.pearl, BlockShape.cube, 0);
      }
    }
  }
  // Lancet windows (y = 3)
  cells[(0, 3, 2)] = (OreType.sapphire, BlockShape.ring, 0);
  cells[(0, 3, -2)] = (OreType.sapphire, BlockShape.ring, 2);
  cells[(-2, 3, 0)] = (OreType.sapphire, BlockShape.ring, 3);
  cells[(2, 3, 0)] = (OreType.sapphire, BlockShape.ring, 1);

  // Clock stage (y = 6..8)
  for (var y = 6; y <= 8; y++) {
    for (var x = -2; x <= 2; x++) {
      for (var z = -2; z <= 2; z++) {
        if (x.abs() != 2 && z.abs() != 2) continue;
        if (y == 6 || y == 8) {
          cells[(x, y, z)] = (OreType.gold, BlockShape.brick, 0);
        } else {
          cells[(x, y, z)] = (OreType.pearl, BlockShape.cube, 0);
        }
      }
    }
  }
  // Four blue faces with gold hands.
  for (final side in [-1, 1]) {
    for (var u = -1; u <= 1; u++) {
      for (var y = 6; y <= 8; y++) {
        final hand = (u == 0 && y == 8) || (u == side && y == 7);
        final ore = hand ? OreType.gold : OreType.sapphire;
        cells[(side * 2, y, u)] = (ore, BlockShape.cube, 0);
        cells[(u, y, side * 2)] = (ore, BlockShape.cube, 0);
      }
    }
  }
  // 4 Clock faces (y = 7)
  cells[(0, 7, 2)] = (OreType.gold, BlockShape.ring, 0);
  cells[(0, 7, -2)] = (OreType.gold, BlockShape.ring, 2);
  cells[(-2, 7, 0)] = (OreType.gold, BlockShape.ring, 3);
  cells[(2, 7, 0)] = (OreType.gold, BlockShape.ring, 1);

  // Belfry (y = 9..10)
  for (final sx in [-1, 1]) {
    for (final sz in [-1, 1]) {
      cells[(sx, 9, sz)] = (OreType.amber, BlockShape.cylinder, 0);
      cells[(sx, 10, sz)] = (OreType.amber, BlockShape.cylinder, 0);
    }
  }
  cells[(0, 9, 0)] = (OreType.gold, BlockShape.star, 0);

  // Spire (y = 11..13)
  for (var x = -1; x <= 1; x++) {
    for (var z = -1; z <= 1; z++) {
      if (x == 0 && z == 0) continue;
      cells[(x, 11, z)] = (OreType.emerald, BlockShape.wedge, _inward(x, z));
    }
  }
  cells[(0, 12, 0)] = (OreType.emerald, BlockShape.cylinder, 0);
  cells[(0, 13, 0)] = (OreType.gold, BlockShape.pyramid, 0);

  return Blueprint('clock_tower', 'Süslü Saat Kulesi', cells);
}

Blueprint _buildTieredPalace() {
  final cells = <Cell, Piece>{};

  // Tier 1 courtyard floor (y = 0, 9x9)
  for (var x = -4; x <= 4; x++) {
    for (var z = -4; z <= 4; z++) {
      cells[(x, 0, z)] = (OreType.obsidian, BlockShape.cube, 0);
    }
  }

  // Tier 1 walls (y = 1..3, hollow 9x9 perimeter)
  for (var y = 1; y <= 3; y++) {
    for (var x = -4; x <= 4; x++) {
      for (var z = -4; z <= 4; z++) {
        if (x.abs() != 4 && z.abs() != 4) continue;
        final isCorner = x.abs() == 4 && z.abs() == 4;
        cells[(x, y, z)] = isCorner
            ? (OreType.amber, BlockShape.cube, 0)
            : (OreType.pearl, BlockShape.cube, 0);
      }
    }
  }
  // Grand entrance & windows
  cells[(0, 1, 4)] = (OreType.amber, BlockShape.cube, 0);
  cells[(0, 2, 4)] = (OreType.gold, BlockShape.ring, 0);
  for (final sx in [-2, 2]) {
    cells[(sx, 2, 4)] = (OreType.ruby, BlockShape.ring, 0);
    cells[(sx, 2, -4)] = (OreType.ruby, BlockShape.ring, 2);
  }
  for (final sz in [-2, 2]) {
    cells[(-4, 2, sz)] = (OreType.ruby, BlockShape.ring, 3);
    cells[(4, 2, sz)] = (OreType.ruby, BlockShape.ring, 1);
  }

  // Step in one block per course so both roofs join the walls below.
  for (var x = -3; x <= 3; x++) {
    for (var z = -3; z <= 3; z++) {
      if (x.abs() != 3 && z.abs() != 3) continue;
      cells[(x, 4, z)] = (OreType.turquoise, BlockShape.wedge, _inward(x, z));
    }
  }
  // 4 Corner minarets (y = 5..7)
  for (final sx in [-4, 4]) {
    for (final sz in [-4, 4]) {
      cells[(sx, 4, sz)] = (OreType.gold, BlockShape.cube, 0);
      cells[(sx, 5, sz)] = (OreType.pearl, BlockShape.cylinder, 0);
      cells[(sx, 6, sz)] = (OreType.pearl, BlockShape.cylinder, 0);
      cells[(sx, 7, sz)] = (OreType.gold, BlockShape.pyramid, 0);
    }
  }

  // Tier 2 pavilion (y = 5..7, hollow 5x5 perimeter)
  for (var y = 5; y <= 7; y++) {
    for (var x = -2; x <= 2; x++) {
      for (var z = -2; z <= 2; z++) {
        if (x.abs() != 2 && z.abs() != 2) continue;
        final isCorner = x.abs() == 2 && z.abs() == 2;
        cells[(x, y, z)] = isCorner
            ? (OreType.gold, BlockShape.cube, 0)
            : (OreType.pearl, BlockShape.cube, 0);
      }
    }
  }
  cells[(0, 6, 2)] = (OreType.sapphire, BlockShape.ring, 0);
  cells[(0, 6, -2)] = (OreType.sapphire, BlockShape.ring, 2);
  cells[(-2, 6, 0)] = (OreType.sapphire, BlockShape.ring, 3);
  cells[(2, 6, 0)] = (OreType.sapphire, BlockShape.ring, 1);

  // Upper roof
  for (var x = -2; x <= 2; x++) {
    for (var z = -2; z <= 2; z++) {
      if (x.abs() != 2 && z.abs() != 2) continue;
      cells[(x, 8, z)] = (OreType.ruby, BlockShape.wedge, _inward(x, z));
    }
  }

  // Tier 3 dome & finial (y = 9..11)
  for (var x = -1; x <= 1; x++) {
    for (var z = -1; z <= 1; z++) {
      if (x == 0 && z == 0) continue;
      cells[(x, 9, z)] = (OreType.gold, BlockShape.cube, 0);
    }
  }
  cells[(0, 10, 0)] = (OreType.gold, BlockShape.cylinder, 0);
  cells[(0, 11, 0)] = (OreType.ruby, BlockShape.star, 0);

  return Blueprint('tiered_palace', 'Katlı Saray', cells);
}

int _inward(int x, int z) =>
    x.abs() >= z.abs() ? (x < 0 ? 0 : 2) : (z < 0 ? 3 : 1);
