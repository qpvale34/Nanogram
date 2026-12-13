import 'free_model.dart';
import '../models/nonogram_puzzle.dart';

final List<Blueprint> blueprints = [
  _buildHouse(),
  _buildCastle(),
  _buildLighthouse(),
  _buildPagoda(),
  _buildWindmill(),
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
