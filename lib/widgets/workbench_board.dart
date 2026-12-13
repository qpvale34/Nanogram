import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';
import '../viewer/voxel_canvas_3d.dart';

enum _BenchAction { hint, resetCamera, quickSolve }

class HoldModelPreview extends StatefulWidget {
  const HoldModelPreview({
    super.key,
    required this.thumbnail,
    required this.buildViewer,
  });

  final Widget thumbnail;
  final Widget Function() buildViewer;

  @override
  State<HoldModelPreview> createState() => _HoldModelPreviewState();
}

class _HoldModelPreviewState extends State<HoldModelPreview> {
  OverlayEntry? _previewOverlay;
  int? _previewPointer;

  void _showPreview(PointerDownEvent event) {
    if (_previewOverlay != null || !mounted) return;
    _previewPointer = event.pointer;
    VoxelCanvas3D.previewHoldNotifier.value = true;
    _previewOverlay = OverlayEntry(
      builder: (context) => Material(
        color: Colors.black54,
        child: Center(
          child: SizedBox(
            width: MediaQuery.sizeOf(context).shortestSide,
            height: MediaQuery.sizeOf(context).shortestSide,
            child: widget.buildViewer(),
          ),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_previewOverlay!);
  }

  void _releasePreview(PointerEvent event) {
    if (_previewPointer == event.pointer) _hidePreview();
  }

  void _hidePreview() {
    _previewPointer = null;
    _previewOverlay?.remove();
    _previewOverlay = null;
    VoxelCanvas3D.previewHoldNotifier.value = false;
  }

  @override
  void deactivate() {
    _hidePreview();
    super.deactivate();
  }

  @override
  void dispose() {
    _hidePreview();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _showPreview,
      onPointerUp: _releasePreview,
      onPointerCancel: _releasePreview,
      behavior: HitTestBehavior.opaque,
      child: widget.thumbnail,
    );
  }
}

class ElectronicsWorkbench extends StatefulWidget {
  const ElectronicsWorkbench({
    super.key,
    required this.puzzle,
    required this.puzzles,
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
  final OreType selectedOre;
  final Map<OreType, int> remainingCounts;
  final ValueChanged<OreType> onSelectOre;
  final ValueChanged<int> onSelectPuzzle;
  final VoidCallback onHint;
  final VoidCallback onResetCamera;
  final VoidCallback onQuickSolve;

  @override
  State<ElectronicsWorkbench> createState() => _ElectronicsWorkbenchState();
}

class _ElectronicsWorkbenchState extends State<ElectronicsWorkbench> {
  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.puzzles.indexOf(widget.puzzle);
    final hasPrev = currentIndex > 0;
    final hasNext =
        currentIndex >= 0 && currentIndex < widget.puzzles.length - 1;

    return CustomPaint(
      key: const ValueKey('workbench'),
      painter: EsdMatSurfacePainter(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('prev_puzzle'),
                    tooltip: 'Önceki model',
                    icon: const Icon(Icons.chevron_left),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: hasPrev
                        ? () => widget.onSelectPuzzle(currentIndex - 1)
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      'Stage ${widget.puzzle.stage} · ${widget.puzzle.level}/3\n${widget.puzzle.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('next_puzzle'),
                    tooltip: 'Sonraki model',
                    icon: const Icon(Icons.chevron_right),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: hasNext
                        ? () => widget.onSelectPuzzle(currentIndex + 1)
                        : null,
                  ),
                  const SizedBox(width: 4),
                  HoldModelPreview(
                    key: ValueKey(
                      'trophy_preview_hold_${widget.puzzle.glbAssetPath}',
                    ),
                    thumbnail: Semantics(
                      key: const ValueKey('trophy_preview_hold'),
                      label: 'Örnek modeli görmek için basılı tut',
                      image: true,
                      child: SizedBox(
                        width: 48,
                        height: 40,
                        child: TrophyThumbnail(
                          assetPath: widget.puzzle.glbAssetPath,
                        ),
                      ),
                    ),
                    buildViewer: () {
                      final assetPath = widget.puzzle.glbAssetPath;
                      return Glb3DViewer(
                        key: ValueKey(assetPath),
                        assetPath: assetPath,
                        autoRotate: true,
                        initialZoom: 1.55,
                      );
                    },
                  ),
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
                        child: Text('Hızlı Çöz'),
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
            const SizedBox(height: 6),
            if (widget.puzzle.stage < 4)
              SizedBox(
                height: 92,
                child: Row(
                  children: [
                    for (final ore in OreType.values.take(5))
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: MoldedOreTray(
                            puzzleId: widget.puzzle.id,
                            trayKey: ValueKey('ore_tray_${ore.name}'),
                            ore: ore,
                            label: ore.shortLabel,
                            count: widget.remainingCounts[ore] ?? 0,
                            selected: widget.selectedOre == ore,
                            onTap: () => widget.onSelectOre(ore),
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final rowOres in [
                    OreType.values.take(5),
                    OreType.values.skip(5),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: SizedBox(
                        height: 74,
                        child: Row(
                          children: [
                            for (final ore in rowOres)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: MoldedOreTray(
                                    puzzleId: widget.puzzle.id,
                                    trayKey: ValueKey('ore_tray_${ore.name}'),
                                    ore: ore,
                                    label: ore.shortLabel,
                                    count: widget.remainingCounts[ore] ?? 0,
                                    selected: widget.selectedOre == ore,
                                    onTap: () => widget.onSelectOre(ore),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class MoldedOreTray extends StatelessWidget {
  const MoldedOreTray({
    super.key,
    this.icon,
    required this.trayKey,
    required this.puzzleId,
    required this.ore,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final Widget? icon;
  final Key trayKey;
  final String puzzleId;
  final OreType ore;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = ore.topColor;
    return GestureDetector(
      key: trayKey,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0E457E) : const Color(0xFF145CA4),
          borderRadius: BorderRadius.circular(8),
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
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Expanded(
                  child: icon ?? TrophyOreIcon(ore: ore, puzzleId: puzzleId),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFFFFFFFF)
                          : const Color(0xFFDBEAFE),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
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

class EsdMatSurfacePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0xFF1E75CB), Color(0xFF1560AC)],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    final Paint grid = Paint()
      ..color = const Color(0x1CFFFFFF)
      ..strokeWidth = 0.7;
    const double step = 18;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    canvas.drawLine(
      Offset.zero,
      Offset(size.width, 0),
      Paint()
        ..color = const Color(0xFF93C5FD)
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant EsdMatSurfacePainter oldDelegate) => false;
}
