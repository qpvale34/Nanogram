import '../models/nonogram_puzzle.dart';

enum BlockShape {
  cube,
  wedge,
  cylinder,
  ring,
  star,
  brick,
  pyramid,
  hexagon,
  crystal,
  dome,
  column,
}

extension ShapeName on BlockShape {
  String get label => const [
    'Küp',
    'Üçgen',
    'Silindir',
    'Halka',
    'Yıldız',
    'Tuğla',
    'Piramit',
    'Altıgen',
    'Kristal',
    'Kubbe',
    'Sütun',
  ][index];
}

typedef Cell = (int, int, int);
// Material, geometry and number of clockwise quarter-turns about the Y axis.
typedef Piece = (OreType, BlockShape, int);
typedef Tool = (OreType, BlockShape);

extension PieceTool on Piece {
  Tool get tool => ($1, $2);
}

class Blueprint {
  Blueprint(this.id, this.title, Map<Cell, Piece> cells)
    : cells = Map.unmodifiable(cells);
  final String id, title;
  final Map<Cell, Piece> cells;
}
