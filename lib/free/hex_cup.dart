import '../models/nonogram_puzzle.dart';
import 'free_model.dart';

final Blueprint hexCup = _buildHexCup();

Blueprint _buildHexCup() {
  final cells = <Cell, Piece>{};

  // Stepped black-gold plinth (y = 0..2)
  for (var x = -3; x <= 3; x++) {
    for (var z = -2; z <= 2; z++) {
      final isEdge = x.abs() == 3 || z.abs() == 2;
      cells[(x, 0, z)] = (
        isEdge ? OreType.obsidian : OreType.gold,
        BlockShape.cube,
        0,
      );
    }
  }

  for (var x = -2; x <= 2; x++) {
    for (var z = -1; z <= 1; z++) {
      final isCorner = x.abs() == 2 && z.abs() == 1;
      cells[(x, 1, z)] = (
        isCorner ? OreType.obsidian : OreType.gold,
        isCorner ? BlockShape.brick : BlockShape.cube,
        0,
      );
    }
  }

  for (var x = -1; x <= 1; x++) {
    for (var z = -1; z <= 1; z++) {
      cells[(x, 2, z)] = (
        (x == 0 && z == 0) ? OreType.gold : OreType.obsidian,
        BlockShape.brick,
        0,
      );
    }
  }

  // Stem (y = 3..4)
  cells[(0, 3, 0)] = const (OreType.gold, BlockShape.cylinder, 0);
  cells[(0, 4, 0)] = const (OreType.gold, BlockShape.cube, 0);

  // Cup base (y = 5)
  for (var x = -1; x <= 1; x++) {
    for (var z = -1; z <= 1; z++) {
      cells[(x, 5, z)] = (OreType.gold, BlockShape.cube, 0);
    }
  }

  // Lower bowl (y = 6)
  for (var x = -2; x <= 2; x++) {
    for (var z = -2; z <= 2; z++) {
      if (x.abs() != 2 && z.abs() != 2) continue;
      cells[(x, 6, z)] = (OreType.gold, BlockShape.cube, 0);
    }
  }

  // Hexagonal faceted chalice body (y = 7..9)
  for (var y = 7; y <= 9; y++) {
    for (var x = -3; x <= 3; x++) {
      for (var z = -2; z <= 2; z++) {
        // Chamfer corners to form a hexagonal silhouette
        if (x.abs() == 3 && z.abs() == 2) continue;
        final isOuter =
            x.abs() == 3 ||
            z.abs() == 2 ||
            (x.abs() == 2 && z.abs() == 1 && y >= 7);
        if (!isOuter) continue;
        if (x.abs() < 2 && z.abs() < 2) continue;
        final isChamfer = x.abs() == 2 && z.abs() == 2;
        cells[(x, y, z)] = (
          OreType.gold,
          isChamfer ? BlockShape.brick : BlockShape.cube,
          0,
        );
      }
    }
  }

  // Faceted gold chalice rim (y = 10)
  for (var x = -3; x <= 3; x++) {
    for (var z = -2; z <= 2; z++) {
      if (x.abs() == 3 && z.abs() == 2) continue;
      if (x.abs() < 2 && z.abs() < 2) continue;
      final isSide = x.abs() == 3 || z.abs() == 2;
      if (!isSide) continue;
      cells[(x, 10, z)] = (OreType.gold, BlockShape.brick, 0);
    }
  }

  // Symmetric curved handles (x = +/-4, +/-5, y = 6..9, z = 0)
  for (final sign in [-1, 1]) {
    cells[(3 * sign, 6, 0)] = (OreType.gold, BlockShape.cube, 0);
    cells[(5 * sign, 6, 0)] = (OreType.gold, BlockShape.brick, 0);
    cells[(5 * sign, 9, 0)] = (OreType.gold, BlockShape.brick, 0);
    cells[(4 * sign, 6, 0)] = (OreType.gold, BlockShape.brick, 0);
    cells[(5 * sign, 7, 0)] = (OreType.gold, BlockShape.cube, 0);
    cells[(5 * sign, 8, 0)] = (OreType.gold, BlockShape.cube, 0);
    cells[(4 * sign, 9, 0)] = (OreType.gold, BlockShape.brick, 0);
  }

  // Prominent turquoise star on front
  cells[(0, 7, 3)] = const (OreType.turquoise, BlockShape.star, 0);

  return Blueprint('hex_cup', 'Altın Kupa', cells);
}
