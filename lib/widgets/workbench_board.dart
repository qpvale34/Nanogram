import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import 'minecraft_hud.dart';

class SideLayerRail extends StatelessWidget {
  const SideLayerRail({
    super.key,
    required this.puzzle,
    required this.selectedLayer,
    required this.confirmedLayers,
    required this.draftLayers,
    required this.onSelectLayer,
  });

  final NonogramPuzzle puzzle;
  final int selectedLayer;
  final List<bool> confirmedLayers;
  final List<List<List<OreType?>>> draftLayers;
  final ValueChanged<int> onSelectLayer;

  int _draftCountForLayer(int y) {
    int count = 0;
    for (final List<OreType?> row in draftLayers[y]) {
      for (final OreType? cell in row) {
        if (cell != null) count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xE8141824),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF334155), width: 1.3),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: List<Widget>.generate(puzzle.height, (int idx) {
          final int y = puzzle.height - 1 - idx;
          final bool isSelected = y == selectedLayer;
          final bool isConfirmed = confirmedLayers[y];
          final int draftCount = _draftCountForLayer(y);
          final OreType primaryOre = puzzle.primaryOreForLayer(y);

          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: idx < puzzle.height - 1 ? 4 : 0),
              child: GestureDetector(
                key: ValueKey<String>('layer_btn_$y'),
                onTap: () => onSelectLayer(y),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF28324B)
                        : isConfirmed
                        ? const Color(0xFF152924)
                        : const Color(0xFF1B2130),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFF3D675)
                          : isConfirmed
                          ? const Color(0xFF10B981)
                          : const Color(0xFF334155),
                      width: isSelected ? 1.8 : 1.1,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'K${y + 1}',
                                style: TextStyle(
                                  color: isSelected
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFFE2E8F0),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (isConfirmed) ...<Widget>[
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.check_circle,
                                  size: 10,
                                  color: Color(0xFF34D399),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          MinecraftOreCubeIcon(ore: primaryOre, size: 14),
                          if (!isConfirmed && draftCount > 0) ...<Widget>[
                            const SizedBox(height: 1),
                            Text(
                              '$draftCount',
                              style: const TextStyle(
                                color: Color(0xFF38BDF8),
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class WorkbenchBoard extends StatelessWidget {
  const WorkbenchBoard({
    super.key,
    required this.puzzle,
    required this.layer,
    required this.isConfirmed,
    required this.draftGrid,
    required this.markedGrid,
    required this.errorCells,
    required this.onCellTap,
    required this.onClearLayer,
    required this.onConfirmLayer,
    required this.onTogglePreview,
  });

  final NonogramPuzzle puzzle;
  final int layer;
  final bool isConfirmed;
  final List<List<OreType?>> draftGrid;
  final List<List<bool>> markedGrid;
  final Set<String> errorCells;
  final void Function(int row, int col) onCellTap;
  final VoidCallback onClearLayer;
  final VoidCallback onConfirmLayer;
  final VoidCallback onTogglePreview;

  @override
  Widget build(BuildContext context) {
    final int d = puzzle.depth;
    final int n = puzzle.size;
    final List<List<OreClue>> rowClues = puzzle.rowCluesForLayer(layer);
    final List<List<OreClue>> colClues = puzzle.colCluesForLayer(layer);
    final int targetCount = puzzle.layerTargetCells(layer);

    int draftCount = 0;
    for (int r = 0; r < d; r++) {
      for (int c = 0; c < n; c++) {
        if (draftGrid[r][c] != null) draftCount++;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF2151A26),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD4AF37), width: 1.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            height: 32,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    isConfirmed
                        ? 'Çalışma Masası · Kat ${layer + 1}/${puzzle.height} · Onaylandı'
                        : 'Çalışma Masası · Kat ${layer + 1}/${puzzle.height} · $draftCount/$targetCount',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFDE68A),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (!isConfirmed)
                  TextButton(
                    onPressed: onClearLayer,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Temizle',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'Model Aşaması',
                  onPressed: onTogglePreview,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: const Icon(
                    Icons.visibility_rounded,
                    size: 17,
                    color: Color(0xFF93C5FD),
                  ),
                ),
                const SizedBox(width: 4),
                ElevatedButton(
                  key: const ValueKey<String>('confirm_layer_btn'),
                  onPressed: isConfirmed ? null : onConfirmLayer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    disabledBackgroundColor: const Color(0xFF1E293B),
                    foregroundColor: const Color(0xFF052E16),
                    disabledForegroundColor: const Color(0xFF64748B),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    isConfirmed ? 'Onaylı' : 'Onayla',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double maxW = constraints.maxWidth;
                final double maxH = constraints.maxHeight;

                final double rowClueW = math.min(82.0, maxW * 0.28);
                final double colClueH = math.min(48.0, maxH * 0.24);
                final double gridSide = math
                    .min(maxW - rowClueW - 8, maxH - colClueH - 6)
                    .clamp(80.0, 260.0);
                final double cellSize = gridSide / n;

                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          SizedBox(width: rowClueW, height: colClueH),
                          const SizedBox(width: 6),
                          ...List<Widget>.generate(n, (int c) {
                            final List<List<OreType?>> grid = isConfirmed
                                ? puzzle.layers[layer]
                                : draftGrid;
                            final bool colOk = puzzle.isColSatisfied(
                              layer,
                              c,
                              grid,
                            );
                            return SizedBox(
                              width: cellSize,
                              height: colClueH,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.bottomCenter,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: colClues[c]
                                      .map(
                                        (OreClue clue) => _ClueBadge(
                                          clue: clue,
                                          satisfied: colOk,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ...List<Widget>.generate(d, (int r) {
                        final List<List<OreType?>> grid = isConfirmed
                            ? puzzle.layers[layer]
                            : draftGrid;
                        final bool rowOk = puzzle.isRowSatisfied(
                          layer,
                          r,
                          grid[r],
                        );
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: rowClueW,
                              height: cellSize,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: rowClues[r]
                                        .map(
                                          (OreClue clue) => Padding(
                                            padding: const EdgeInsets.only(
                                              left: 2,
                                            ),
                                            child: _ClueBadge(
                                              clue: clue,
                                              satisfied: rowOk,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            ...List<Widget>.generate(n, (int c) {
                              final OreType? ore = isConfirmed
                                  ? puzzle.layers[layer][r][c]
                                  : draftGrid[r][c];
                              final bool marked =
                                  !isConfirmed && markedGrid[r][c];
                              final bool hasError = errorCells.contains(
                                '${r}_$c',
                              );

                              return GestureDetector(
                                key: ValueKey<String>('wb_cell_${r}_$c'),
                                onTap: () => onCellTap(r, c),
                                child: Container(
                                  width: cellSize,
                                  height: cellSize,
                                  padding: const EdgeInsets.all(2),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: ore != null
                                          ? ore.darkColor.withValues(
                                              alpha: 0.45,
                                            )
                                          : const Color(0xFF0F1420),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: hasError
                                            ? const Color(0xFFEF4444)
                                            : ore != null
                                            ? ore.topColor
                                            : marked
                                            ? const Color(0xFFF59E0B)
                                            : const Color(0xFF334155),
                                        width: hasError ? 2.0 : 1.1,
                                      ),
                                    ),
                                    child: Center(
                                      child: ore != null
                                          ? MinecraftOreCubeIcon(
                                              ore: ore,
                                              size: (cellSize * 0.62).clamp(
                                                12.0,
                                                30.0,
                                              ),
                                            )
                                          : marked
                                          ? Text(
                                              'X',
                                              style: TextStyle(
                                                color: const Color(0xFFF59E0B),
                                                fontSize: (cellSize * 0.42)
                                                    .clamp(10.0, 18.0),
                                                fontWeight: FontWeight.w900,
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ClueBadge extends StatelessWidget {
  const _ClueBadge({required this.clue, required this.satisfied});

  final OreClue clue;
  final bool satisfied;

  @override
  Widget build(BuildContext context) {
    final Color bg = satisfied
        ? const Color(0xFF065F46)
        : (clue.ore?.baseColor ?? const Color(0xFF334155));
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: satisfied
              ? const Color(0xFF34D399)
              : (clue.ore?.topColor ?? const Color(0xFF64748B)),
          width: 0.9,
        ),
      ),
      child: Text(
        '${clue.count}',
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
