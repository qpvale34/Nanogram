import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import '../models/trophy_mission.dart';
import '../viewer/glb_3d_viewer.dart';
import 'mission_strip.dart';

enum _BenchAction { hint, resetCamera, quickSolve }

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
    this.mission,
    this.cueText,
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
  final TrophyMission? mission;
  final String? cueText;

  @override
  State<ElectronicsWorkbench> createState() => _ElectronicsWorkbenchState();
}

class _ElectronicsWorkbenchState extends State<ElectronicsWorkbench> {
  OverlayEntry? _previewOverlay;

  int? _previewPointer;

  void _showPreview(PointerDownEvent event) {
    if (_previewOverlay != null || !mounted) return;
    _previewPointer = event.pointer;
    final assetPath = widget.puzzle.glbAssetPath;
    final animate = !MediaQuery.disableAnimationsOf(context);
    _previewOverlay = OverlayEntry(
      builder: (context) => AbsorbPointer(
        child: Material(
          color: Colors.black54,
          child: Center(
            child: SizedBox(
              width: MediaQuery.sizeOf(context).shortestSide,
              height: MediaQuery.sizeOf(context).shortestSide,
              child: Glb3DViewer(
                key: ValueKey(assetPath),
                assetPath: assetPath,
                autoRotate: animate,
                initialZoom: 1.55,
              ),
            ),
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
  }

  @override
  void didUpdateWidget(covariant ElectronicsWorkbench oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.puzzle.glbAssetPath != widget.puzzle.glbAssetPath) {
      _hidePreview();
    }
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
    final currentIndex = widget.puzzles.indexOf(widget.puzzle);
    final hasPrev = currentIndex > 0;
    final hasNext =
        currentIndex >= 0 && currentIndex < widget.puzzles.length - 1;

    return CustomPaint(
      key: const ValueKey('workbench'),
      painter: _EsdMatSurfacePainter(),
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
                      widget.puzzle.title,
                      maxLines: 1,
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
                  Listener(
                    key: const ValueKey('trophy_preview_hold'),
                    onPointerDown: _showPreview,
                    onPointerUp: _releasePreview,
                    onPointerCancel: _releasePreview,
                    behavior: HitTestBehavior.opaque,
                    child: Semantics(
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
            if (widget.mission != null) ...<Widget>[
              const SizedBox(height: 6),
              MissionStrip(
                mission: widget.mission!,
                accentColor: widget.puzzle.accentColor,
                cueText: widget.cueText,
              ),
            ],
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF151923),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF282F40), width: 1),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x77000000),
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                  BoxShadow(
                    color: Color(0x18FFFFFF),
                    offset: Offset(0, -1),
                    blurRadius: 2,
                  ),
                ],
              ),
              child: SizedBox(
                height: 68,
                child: Row(
                  children: [
                    for (final ore in OreType.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: _MoldedOreTray(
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
      ),
    );
  }
}

class _MoldedOreTray extends StatelessWidget {
  const _MoldedOreTray({
    required this.trayKey,
    required this.puzzleId,
    required this.ore,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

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
          color: selected ? const Color(0xFF0E121B) : const Color(0xFF1E2433),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.85)
                : const Color(0xFF2E364A),
            width: selected ? 1.6 : 1.0,
          ),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: accent.withValues(alpha: 0.25),
                    blurRadius: 6,
                    spreadRadius: 0.5,
                  ),
                  const BoxShadow(
                    color: Color(0x99000000),
                    offset: Offset(0, 1),
                    blurRadius: 2,
                  ),
                ]
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x88000000),
                    offset: Offset(2, 3),
                    blurRadius: 4,
                  ),
                  BoxShadow(
                    color: Color(0x1EFFFFFF),
                    offset: Offset(-1, -1),
                    blurRadius: 3,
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
                  child: TrophyOreIcon(ore: ore, puzzleId: puzzleId),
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

class _EsdMatSurfacePainter extends CustomPainter {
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
  bool shouldRepaint(covariant _EsdMatSurfacePainter oldDelegate) => false;
}
