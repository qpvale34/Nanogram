import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import 'minecraft_hud.dart';

/// Vertical right-hand tier selector rail (K5 top -> K1 bottom).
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
      width: 56,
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

/// First-person blue ESD silicone electronics repair mat workbench
/// featuring molded top ore organizer bins, an OWON-style mini Digital
/// Multimeter LCD readout, a custom-painted 3D perspective hollow 1x5 open
/// cube chamber frame with Nonogram clues, and a bottom 0..40 cm metric ruler.
class ElectronicsWorkbench extends StatelessWidget {
  const ElectronicsWorkbench({
    super.key,
    required this.puzzle,
    required this.layer,
    required this.isConfirmed,
    required this.confirmedLayers,
    required this.draftLayers,
    required this.markedRow,
    required this.selectedOre,
    required this.remainingCounts,
    required this.errorSlots,
    required this.exploded,
    required this.onSelectOre,
    required this.onSlotTap,
    required this.onClearLayer,
    required this.onConfirmLayer,
    required this.onTogglePreview,
  });

  final NonogramPuzzle puzzle;
  final int layer;
  final bool isConfirmed;
  final List<bool> confirmedLayers;
  final List<List<List<OreType?>>> draftLayers;
  final List<bool> markedRow;
  final OreType? selectedOre;
  final Map<OreType, int> remainingCounts;
  final Set<int> errorSlots;
  final bool exploded;
  final ValueChanged<OreType?> onSelectOre;
  final ValueChanged<int> onSlotTap;
  final VoidCallback onClearLayer;
  final VoidCallback onConfirmLayer;
  final VoidCallback onTogglePreview;

  @override
  Widget build(BuildContext context) {
    final int n = puzzle.size;
    final List<OreType?> activeRow = isConfirmed
        ? puzzle.layers[layer][0]
        : draftLayers[layer][0];
    final List<OreClue> rowClues = puzzle.rowCluesForLayer(layer).first;
    final bool rowSatisfied = puzzle.isRowSatisfied(layer, 0, activeRow);
    final List<List<OreClue>> colClues = puzzle.colClues;
    final int targetCount = puzzle.layerTargetCells(layer);

    int draftCount = 0;
    for (int c = 0; c < n; c++) {
      if (activeRow[c] != null) draftCount++;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        painter: _EsdMatSurfacePainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(7, 6, 7, 4),
          child: Column(
            children: <Widget>[
              // 1. Top Molded Blue Organizer Trays (5 Ores + X) + OWON Mini LCD
              SizedBox(
                height: 46,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          for (final OreType ore in OreType.values)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 3),
                                child: _MoldedOreTray(
                                  trayKey: ValueKey<String>(
                                    'ore_tray_${ore.name}',
                                  ),
                                  ore: ore,
                                  label: ore.label,
                                  count: remainingCounts[ore] ?? 0,
                                  selected: selectedOre == ore,
                                  onTap: () => onSelectOre(ore),
                                ),
                              ),
                            ),
                          Expanded(
                            child: _MoldedOreTray(
                              trayKey: const ValueKey<String>('ore_tray_mark'),
                              ore: null,
                              label: 'İşaret',
                              count: 0,
                              selected: selectedOre == null,
                              onTap: () => onSelectOre(null),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    _OwonMiniMultimeter(
                      layer: layer,
                      totalLayers: puzzle.height,
                      draftCount: draftCount,
                      targetCount: targetCount,
                      isConfirmed: isConfirmed,
                      exploded: exploded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),

              // 2. Molded Silicone Instrument Strip: Row Clue + Actions
              Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF135EA6),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: const Color(0xFF42A5F5).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              'K${layer + 1} Satır:',
                              style: const TextStyle(
                                color: Color(0xFFE0F2FE),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            ...rowClues.map(
                              (OreClue clue) => Padding(
                                padding: const EdgeInsets.only(right: 3),
                                child: _ClueBadge(
                                  clue: clue,
                                  satisfied: rowSatisfied,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!isConfirmed)
                      TextButton(
                        onPressed: onClearLayer,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 24),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Temizle',
                          style: TextStyle(
                            color: Color(0xFFBAE6FD),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Model Aşaması',
                      onPressed: onTogglePreview,
                      padding: const EdgeInsets.all(2),
                      constraints: const BoxConstraints(
                        minWidth: 26,
                        minHeight: 24,
                      ),
                      icon: const Icon(
                        Icons.visibility_rounded,
                        size: 16,
                        color: Color(0xFFE0F2FE),
                      ),
                    ),
                    const SizedBox(width: 3),
                    ElevatedButton(
                      key: const ValueKey<String>('confirm_layer_btn'),
                      onPressed: isConfirmed ? null : onConfirmLayer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        disabledBackgroundColor: const Color(0xFF0E4A84),
                        foregroundColor: const Color(0xFF052E16),
                        disabledForegroundColor: const Color(0xFF93C5FD),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(0, 24),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(
                        isConfirmed ? 'Onaylı' : 'Onayla',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),

              // 3. Center Work Area: Vertical Column Clues + 3D Hollow 1x5 Cube Frame
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double maxW = constraints.maxWidth;
                    final double maxH = constraints.maxHeight;

                    final double colClueH = (maxH * 0.34).clamp(24.0, 52.0);
                    final double availFrameH = math.max(
                      40.0,
                      maxH - colClueH - 4,
                    );
                    final double frameW = math.min(maxW, availFrameH * 5.2);
                    final double slotW = frameW / n;
                    final double frameH = math
                        .min(availFrameH, slotW * 1.12)
                        .clamp(38.0, 118.0);

                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          SizedBox(
                            width: frameW,
                            height: colClueH,
                            child: Row(
                              children: List<Widget>.generate(n, (int c) {
                                final bool colOk = puzzle.isFullColSatisfied(
                                  c,
                                  confirmedLayers,
                                  draftLayers,
                                );
                                return SizedBox(
                                  width: slotW,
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
                            ),
                          ),
                          const SizedBox(height: 3),
                          SizedBox(
                            width: frameW,
                            height: frameH,
                            child: Stack(
                              children: <Widget>[
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _HollowCubeFramePainter(
                                      slotCount: n,
                                      activeRow: activeRow,
                                      markedRow: markedRow,
                                      errorSlots: errorSlots,
                                      isConfirmed: isConfirmed,
                                    ),
                                  ),
                                ),
                                Row(
                                  children: List<Widget>.generate(n, (int c) {
                                    final OreType? ore = activeRow[c];
                                    final bool marked =
                                        !isConfirmed && markedRow[c];
                                    final double cubeSize =
                                        (math.min(slotW, frameH) * 0.54).clamp(
                                          16.0,
                                          44.0,
                                        );
                                    return Expanded(
                                      child: GestureDetector(
                                        key: ValueKey<String>('wb_slot_$c'),
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => onSlotTap(c),
                                        child: Center(
                                          child: ore != null
                                              ? Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 4,
                                                      ),
                                                  child: Stack(
                                                    alignment: Alignment.center,
                                                    children: <Widget>[
                                                      Transform.translate(
                                                        offset: Offset(
                                                          0,
                                                          cubeSize * 0.32,
                                                        ),
                                                        child: Container(
                                                          width:
                                                              cubeSize * 0.82,
                                                          height:
                                                              cubeSize * 0.24,
                                                          decoration: BoxDecoration(
                                                            color: const Color(
                                                              0x66061830,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  12,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                      MinecraftOreCubeIcon(
                                                        ore: ore,
                                                        size: cubeSize,
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              : marked
                                              ? Text(
                                                  'X',
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0xFFFDE047,
                                                    ),
                                                    fontSize: (cubeSize * 0.56)
                                                        .clamp(12.0, 22.0),
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                )
                                              : Text(
                                                  'S${c + 1}',
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0x77BAE6FD,
                                                    ),
                                                    fontSize: (cubeSize * 0.28)
                                                        .clamp(8.5, 11.5),
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 3),

              // 4. Bottom Printed White Metric Ruler (0 .. 40 cm)
              const SizedBox(
                height: 18,
                width: double.infinity,
                child: CustomPaint(painter: _MetricRulerPainter()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoldedOreTray extends StatelessWidget {
  const _MoldedOreTray({
    required this.trayKey,
    required this.ore,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final Key trayKey;
  final OreType? ore;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = ore?.topColor ?? const Color(0xFFF59E0B);
    return GestureDetector(
      key: trayKey,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0E457E) : const Color(0xFF145CA4),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: selected
                ? accent
                : const Color(0xFF64B5F6).withValues(alpha: 0.45),
            width: selected ? 1.8 : 1.0,
          ),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: accent.withValues(alpha: 0.42),
                    blurRadius: 6,
                  ),
                ]
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x33072445),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MinecraftOreCubeIcon(ore: ore, size: 19),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFFFFFFFF)
                          : const Color(0xFFDBEAFE),
                      fontSize: 9.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (count > 0)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3.5,
                    vertical: 0.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xDD0B2545),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: accent, width: 0.8),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OwonMiniMultimeter extends StatelessWidget {
  const _OwonMiniMultimeter({
    required this.layer,
    required this.totalLayers,
    required this.draftCount,
    required this.targetCount,
    required this.isConfirmed,
    required this.exploded,
  });

  final int layer;
  final int totalLayers;
  final int draftCount;
  final int targetCount;
  final bool isConfirmed;
  final bool exploded;

  @override
  Widget build(BuildContext context) {
    final String statusText = exploded
        ? 'OVERLOAD'
        : isConfirmed
        ? 'OK ✓'
        : '$draftCount/$targetCount BLK';
    final Color lcdBg = exploded
        ? const Color(0xFF7F1D1D)
        : const Color(0xFFC7D8B6);
    final Color lcdFg = exploded
        ? const Color(0xFFFEE2E2)
        : const Color(0xFF102116);

    return Container(
      width: 96,
      padding: const EdgeInsets.fromLTRB(5, 3, 5, 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E242E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: exploded ? const Color(0xFFEF4444) : const Color(0xFF475569),
          width: exploded ? 1.6 : 1.1,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x66061830),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Text(
                'OWON',
                style: TextStyle(
                  color: Color(0xFF38BDF8),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: exploded
                      ? const Color(0xFFEF4444)
                      : isConfirmed
                      ? const Color(0xFF10B981)
                      : const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: lcdBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFF0F172A), width: 1),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'KAT ${layer + 1}/$totalLayers',
                      style: TextStyle(
                        color: lcdFg,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                    ),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: lcdFg,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the textured blue ESD silicone electronics mat base with raised rim,
/// molded divider seams, and tiny recessed screw wells along the sides.
class _EsdMatSurfacePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final RRect outer = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(14),
    );

    // Silicone mat blue gradient matching calismamasasi.png
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xFF2188E5),
            Color(0xFF1976D2),
            Color(0xFF1565C0),
          ],
        ).createShader(rect),
    );

    // Molded raised silicone perimeter lip
    canvas.drawRRect(
      outer.deflate(1.2),
      Paint()
        ..color = const Color(0xFF64B5F6).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawRRect(
      outer.deflate(3.5),
      Paint()
        ..color = const Color(0xFF0D47A1).withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Subtle molded silicone work-zone grid outline in center
    final RRect workZone = RRect.fromRectAndRadius(
      Rect.fromLTRB(6, 86, size.width - 6, size.height - 22),
      const Radius.circular(8),
    );
    if (workZone.height > 20) {
      canvas.drawRRect(
        workZone,
        Paint()..color = const Color(0xFF1360AE).withValues(alpha: 0.42),
      );
      canvas.drawRRect(
        workZone,
        Paint()
          ..color = const Color(0xFF42A5F5).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    // Tiny molded screw-organizer dots on left and right margins
    final Paint dotFill = Paint()
      ..color = const Color(0xFF0D47A1).withValues(alpha: 0.55);
    final Paint dotRim = Paint()
      ..color = const Color(0xFF64B5F6).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    if (size.height > 150) {
      const double yStart = 96;
      final double yEnd = size.height - 30;
      const int dots = 4;
      for (int i = 0; i < dots; i++) {
        final double dy = yStart + (yEnd - yStart) * (i / (dots - 1));
        for (final double dx in <double>[11, size.width - 11]) {
          canvas.drawCircle(Offset(dx, dy), 2.2, dotFill);
          canvas.drawCircle(Offset(dx, dy), 2.2, dotRim);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EsdMatSurfacePainter oldDelegate) => false;
}

/// Custom-painted 3D perspective hollow 1x5 open cube chamber frame resting
/// directly on the blue ESD silicone mat. Each slot renders outer rim walls,
/// recessed inner back wall, sloping floor, top lip, and inner 3D partitions.
class _HollowCubeFramePainter extends CustomPainter {
  _HollowCubeFramePainter({
    required this.slotCount,
    required this.activeRow,
    required this.markedRow,
    required this.errorSlots,
    required this.isConfirmed,
  });

  final int slotCount;
  final List<OreType?> activeRow;
  final List<bool> markedRow;
  final Set<int> errorSlots;
  final bool isConfirmed;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double slotW = w / slotCount;
    final double depthX = (slotW * 0.14).clamp(4.0, 10.0);
    final double depthTop = (h * 0.16).clamp(5.0, 12.0);
    final double depthBot = (h * 0.18).clamp(6.0, 14.0);
    final double centerX = w * 0.5;

    // Grounded contact shadow under the 3D hollow 1x5 frame on the blue mat
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 4, w - 4, h - 2),
        const Radius.circular(8),
      ),
      Paint()
        ..color = const Color(0x5504162E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    for (int i = 0; i < slotCount; i++) {
      final double x0 = i * slotW;
      final double x1 = (i + 1) * slotW;
      final OreType? ore = activeRow[i];
      final bool hasError = errorSlots.contains(i);
      final bool marked = !isConfirmed && markedRow[i];

      // 1-point perspective shift toward frame center for authentic 3D depth
      final double mid = (x0 + x1) * 0.5;
      final double perspBias = ((centerX - mid) / w) * depthX * 0.9;

      final Offset fTL = Offset(x0 + 2, 2);
      final Offset fTR = Offset(x1 - 2, 2);
      final Offset fBR = Offset(x1 - 2, h - 2);
      final Offset fBL = Offset(x0 + 2, h - 2);

      final Offset bTL = Offset(x0 + depthX + perspBias, depthTop);
      final Offset bTR = Offset(x1 - depthX + perspBias, depthTop);
      final Offset bBR = Offset(x1 - depthX + perspBias, h - depthBot);
      final Offset bBL = Offset(x0 + depthX + perspBias, h - depthBot);

      final Color backColor = hasError
          ? const Color(0xFF45141C)
          : isConfirmed
          ? const Color(0xFF0E3A3C)
          : const Color(0xFF0B2F59);
      final Color floorColor = hasError
          ? const Color(0xFF5D1A24)
          : ore != null
          ? Color.lerp(const Color(0xFF144B85), ore.darkColor, 0.35)!
          : const Color(0xFF144B85);
      const Color ceilingColor = Color(0xFF072140);
      const Color leftWallColor = Color(0xFF0E3B6E);
      const Color rightWallColor = Color(0xFF11467F);

      // Inner back wall
      final Path backWall = Path()
        ..moveTo(bTL.dx, bTL.dy)
        ..lineTo(bTR.dx, bTR.dy)
        ..lineTo(bBR.dx, bBR.dy)
        ..lineTo(bBL.dx, bBL.dy)
        ..close();
      canvas.drawPath(backWall, Paint()..color = backColor);

      // Inner ceiling (top recessed wall)
      final Path ceiling = Path()
        ..moveTo(fTL.dx, fTL.dy)
        ..lineTo(fTR.dx, fTR.dy)
        ..lineTo(bTR.dx, bTR.dy)
        ..lineTo(bTL.dx, bTL.dy)
        ..close();
      canvas.drawPath(ceiling, Paint()..color = ceilingColor);

      // Inner floor (bottom recessed surface where cube rests)
      final Path floor = Path()
        ..moveTo(fBL.dx, fBL.dy)
        ..lineTo(fBR.dx, fBR.dy)
        ..lineTo(bBR.dx, bBR.dy)
        ..lineTo(bBL.dx, bBL.dy)
        ..close();
      canvas.drawPath(floor, Paint()..color = floorColor);

      // Inner left partition wall
      final Path leftWall = Path()
        ..moveTo(fTL.dx, fTL.dy)
        ..lineTo(bTL.dx, bTL.dy)
        ..lineTo(bBL.dx, bBL.dy)
        ..lineTo(fBL.dx, fBL.dy)
        ..close();
      canvas.drawPath(leftWall, Paint()..color = leftWallColor);

      // Inner right partition wall
      final Path rightWall = Path()
        ..moveTo(fTR.dx, fTR.dy)
        ..lineTo(bTR.dx, bTR.dy)
        ..lineTo(bBR.dx, bBR.dy)
        ..lineTo(fBR.dx, fBR.dy)
        ..close();
      canvas.drawPath(rightWall, Paint()..color = rightWallColor);

      // Crisp inner depth corner edges
      final Paint innerEdge = Paint()
        ..color = hasError ? const Color(0xBBFCA5A5) : const Color(0x6664B5F6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      canvas.drawPath(backWall, innerEdge);
      canvas.drawLine(fTL, bTL, innerEdge);
      canvas.drawLine(fTR, bTR, innerEdge);
      canvas.drawLine(fBR, bBR, innerEdge);
      canvas.drawLine(fBL, bBL, innerEdge);

      // Front chamfered open cube frame rim
      final Color rimColor = hasError
          ? const Color(0xFFEF4444)
          : isConfirmed
          ? const Color(0xFF34D399)
          : ore != null
          ? ore.topColor
          : marked
          ? const Color(0xFFF59E0B)
          : const Color(0xFF90CAF9);
      canvas.drawRect(
        Rect.fromLTRB(fTL.dx, fTL.dy, fBR.dx, fBR.dy),
        Paint()
          ..color = rimColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = hasError ? 2.2 : 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HollowCubeFramePainter oldDelegate) => true;
}

/// Prints a crisp white 0..40 cm metric ruler along the bottom edge of the
/// blue ESD silicone electronics mat (matching calismamasasi.png).
class _MetricRulerPainter extends CustomPainter {
  const _MetricRulerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double left = 8;
    final double right = size.width - 8;
    final double span = math.max(10.0, right - left);
    const int maxCm = 40;

    final Paint baseline = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(left, 1.5), Offset(right, 1.5), baseline);

    final Paint tickPaint = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..strokeWidth = 0.95;

    for (int halfCm = 0; halfCm <= maxCm * 2; halfCm++) {
      final double t = halfCm / (maxCm * 2);
      final double x = left + span * t;
      final bool isMajor = halfCm % 10 == 0;
      final bool isCm = halfCm % 2 == 0;
      final double tickH = isMajor ? 7.5 : (isCm ? 5.0 : 3.0);
      canvas.drawLine(Offset(x, 1.5), Offset(x, 1.5 + tickH), tickPaint);

      if (isMajor) {
        final int cmVal = halfCm ~/ 2;
        final String label = cmVal == maxCm ? '40 cm' : '$cmVal';
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              color: Color(0xF0FFFFFF),
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final double dx = (x - tp.width * 0.5).clamp(
          0.0,
          math.max(0.0, size.width - tp.width),
        );
        tp.paint(canvas, Offset(dx, 9.2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MetricRulerPainter oldDelegate) => false;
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
      margin: const EdgeInsets.only(bottom: 1.5),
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
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
