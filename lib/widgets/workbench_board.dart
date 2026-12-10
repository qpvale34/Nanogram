import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';
import 'minecraft_hud.dart';

enum _BenchAction { hint, resetCamera, quickSolve }

class ElectronicsWorkbench extends StatefulWidget {
  const ElectronicsWorkbench({
    super.key,
    required this.puzzle,
    required this.puzzles,
    required this.layer,
    required this.selectedOre,
    required this.remainingCounts,
    required this.onSelectOre,
    required this.onSelectPuzzle,
    required this.onHint,
    required this.onResetCamera,
    required this.onQuickSolve,
  });

  final NonogramPuzzle puzzle;
  final List<NonogramPuzzle> puzzles;
  final int layer;
  final OreType? selectedOre;
  final Map<OreType, int> remainingCounts;
  final ValueChanged<OreType?> onSelectOre;
  final ValueChanged<int> onSelectPuzzle;
  final VoidCallback onHint, onResetCamera, onQuickSolve;

  @override
  State<ElectronicsWorkbench> createState() => _ElectronicsWorkbenchState();
}

class _ElectronicsWorkbenchState extends State<ElectronicsWorkbench> {
  bool folded = false;
  void _showExample() {
    final puzzle = widget.puzzle;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 420),
          child: Column(
            children: [
              ListTile(
                title: Text(puzzle.title),
                subtitle: const Text('Tamamlanmış model'),
                trailing: IconButton(
                  tooltip: 'Kapat',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: Glb3DViewer(
                  assetPath: puzzle.glbAssetPath,
                  autoRotate: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clues = widget.puzzle.rowCluesForLayer(widget.layer).first;
    return GestureDetector(
      key: const ValueKey('workbench'),
      behavior: HitTestBehavior.opaque,
      onLongPress: _showExample,
      child: CustomPaint(
        painter: _EsdMatSurfacePainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 38,
                child: Row(
                  children: [
                    Expanded(
                      child: PopupMenuButton<int>(
                        key: const ValueKey('puzzle_picker'),
                        tooltip: '',
                        onSelected: widget.onSelectPuzzle,
                        itemBuilder: (_) => [
                          for (int i = 0; i < widget.puzzles.length; i++)
                            PopupMenuItem(
                              value: i,
                              child: Text(widget.puzzles[i].title),
                            ),
                        ],
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.puzzle.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    Text('Kat ${widget.layer + 1}/${widget.puzzle.height}'),
                    PopupMenuButton<_BenchAction>(
                      key: const ValueKey('bench_tools'),
                      tooltip: '',
                      onSelected: (action) {
                        switch (action) {
                          case _BenchAction.hint:
                            widget.onHint();
                          case _BenchAction.resetCamera:
                            widget.onResetCamera();
                          case _BenchAction.quickSolve:
                            widget.onQuickSolve();
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: _BenchAction.hint,
                          child: Text('İpucu'),
                        ),
                        PopupMenuItem(
                          value: _BenchAction.resetCamera,
                          child: Text('Kamerayı Sıfırla'),
                        ),
                        PopupMenuItem(
                          value: _BenchAction.quickSolve,
                          child: Text('Hızlı çöz'),
                        ),
                      ],
                      child: Semantics(
                        label: 'Masa araçları',
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(Icons.more_horiz),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!folded)
                SizedBox(
                  height: 46,
                  child: Row(
                    children: [
                      for (final ore in <OreType?>[...OreType.values, null])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: _MoldedOreTray(
                              trayKey: ValueKey(
                                'ore_tray_${ore?.name ?? 'mark'}',
                              ),
                              ore: ore,
                              label: ore?.shortLabel ?? 'İşaret',
                              count: widget.remainingCounts[ore] ?? 0,
                              selected: widget.selectedOre == ore,
                              onTap: () => widget.onSelectOre(ore),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (!folded)
                SizedBox(
                  height: 24,
                  child: Row(
                    children: [
                      const Text('Satır ', style: TextStyle(fontSize: 12)),
                      for (final clue in clues)
                        Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: _ClueBadge(clue: clue, satisfied: false),
                        ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      onTap: _showExample,
                      child: const Text(
                        'Örnek için masaya basılı tut',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      minimumSize: const Size(0, 32),
                    ),
                    onPressed: () => setState(() => folded = !folded),
                    child: Text(folded ? 'Masayı Aç' : 'Masayı Gizle'),
                  ),
                ],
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
