import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';
import '../services/game_feedback.dart';
import '../services/studio_shop.dart';
import '../settings/game_settings.dart';
import '../viewer/voxel_canvas_3d.dart';
import 'bench_tools.dart';
import 'stage_controls.dart';

class SwipeFillButton extends StatelessWidget {
  const SwipeFillButton({super.key, this.practiceValue, this.onPracticeChanged})
    : assert((practiceValue == null) == (onPracticeChanged == null));

  final bool? practiceValue;
  final ValueChanged<bool>? onPracticeChanged;

  @override
  Widget build(BuildContext context) {
    final enabled = practiceValue ?? GameSettingsScope.of(context).swipeFill;
    final label = context.tr('Kaydır-doldur', 'Swipe to fill');
    final state = enabled
        ? context.tr('Açık', 'On')
        : context.tr('Kapalı', 'Off');
    final color = enabled ? const Color(0xff5eeafa) : const Color(0xffa5b6c8);
    return Semantics(
      button: true,
      toggled: enabled,
      label: label,
      child: Tooltip(
        message: '$label · $state',
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('swipe_fill_toggle'),
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              GameFeedback.button(context);
              if (onPracticeChanged != null) {
                onPracticeChanged!(!enabled);
              } else {
                GameSettingsScope.controllerOf(context).setSwipeFill(!enabled);
              }
            },
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    color: enabled
                        ? const Color(0xff10384e)
                        : const Color(0xff0a1727),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: color.withValues(alpha: enabled ? .85 : .35),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.swipe_rounded, size: 13, color: color),
                      Icon(
                        enabled
                            ? Icons.toggle_on_rounded
                            : Icons.toggle_off_rounded,
                        size: 12,
                        color: color,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HoldModelPreview extends StatefulWidget {
  const HoldModelPreview({
    super.key,
    required this.thumbnail,
    required this.buildViewer,
    this.onInspected,
  });

  final Widget thumbnail;
  final Widget Function() buildViewer;
  final VoidCallback? onInspected;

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
    if (_previewPointer != event.pointer) return;
    _hidePreview();
    if (event is PointerUpEvent) widget.onInspected?.call();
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
    required this.onSelectOre,
    required this.onSelectPuzzle,
    this.canAdvance = true,
    this.onOpened,
    this.onCanceled,
    required this.onLibrary,
    required this.onRestart,
    required this.onResetView,
    required this.onQuickSolve,
  });

  final NonogramPuzzle puzzle;
  final List<NonogramPuzzle> puzzles;
  final OreType? selectedOre;
  final ValueChanged<OreType> onSelectOre;
  final ValueChanged<int> onSelectPuzzle;
  final bool canAdvance;
  final VoidCallback? onOpened, onCanceled;
  final VoidCallback onLibrary;
  final VoidCallback onRestart;
  final VoidCallback onResetView;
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
      painter: EsdMatSurfacePainter(skin: StudioScope.bench(context)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 68,
              child: Row(
                children: [
                  Expanded(
                    child: StageSelector(
                      stage: widget.puzzle.stage,
                      level: widget.puzzle.level,
                      title: widget.puzzle.title,
                      previous: hasPrev
                          ? () => widget.onSelectPuzzle(currentIndex - 1)
                          : null,
                      next: hasNext && widget.canAdvance
                          ? () => widget.onSelectPuzzle(currentIndex + 1)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 4),
                  HoldModelPreview(
                    key: ValueKey(
                      'trophy_preview_hold_${widget.puzzle.glbAssetPath}',
                    ),
                    thumbnail: Semantics(
                      key: const ValueKey('trophy_preview_hold'),
                      label: context.tr(
                        'Örnek modeli görmek için basılı tut',
                        'Hold to preview sample model',
                      ),
                      image: true,
                      child: SizedBox(
                        width: 80,
                        height: 68,
                        child: GlbMeshIcon(
                          mesh: GlbLoader.fromAsset(widget.puzzle.glbAssetPath),
                          zoom: 1.85,
                        ),
                      ),
                    ),
                    buildViewer: () {
                      final assetPath = widget.puzzle.glbAssetPath;
                      return Glb3DViewer(
                        key: ValueKey(assetPath),
                        assetPath: assetPath,
                        autoRotate: GameSettingsScope.of(context)
                            .autoRotatePreview,
                        frontPreview: true,
                        initialZoom: Glb3DViewer.maxZoom,
                      );
                    },
                  ),
                  const SwipeFillButton(),
                  BenchTools(
                    onOpened: widget.onOpened,
                    onCanceled: widget.onCanceled,
                    onLibrary: widget.onLibrary,
                    onRestart: widget.onRestart,
                    onResetView: widget.onResetView,
                    onQuickSolve: widget.onQuickSolve,
                  ),
                ],
              ),
            ),
            for (final row in [
              nanogramOres.take(5),
              if (widget.puzzle.stage >= 4) nanogramOres.skip(5),
            ]) ...[
              const SizedBox(height: 4),
              SizedBox(
                height: widget.puzzle.stage < 4 ? 56 : 50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final ore in row)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 62),
                            child: MoldedOreTray(
                              puzzleId: widget.puzzle.id,
                              trayKey: ValueKey('ore_tray_${ore.name}'),
                              ore: ore,
                              label: context.localized(ore.label),
                              selected: widget.selectedOre == ore,
                              onTap: () => widget.onSelectOre(ore),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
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
    required this.selected,
    required this.onTap,
  });

  final Widget? icon;
  final Key trayKey;
  final String puzzleId;
  final OreType ore;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = ore.topColor;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        enableFeedback: false,
        child: GestureDetector(
          key: trayKey,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF0E457E)
                  : const Color(0xFF145CA4),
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
            child: SizedBox.expand(
              child: icon ?? TrophyOreIcon(ore: ore, puzzleId: puzzleId),
            ),
          ),
        ),
      ),
    );
  }
}

class EsdMatSurfacePainter extends CustomPainter {
  const EsdMatSurfacePainter({this.skin = Studio.benchStandard});

  final Studio skin;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final (
      List<Color> bgColors,
      Color gridColor,
      Color topTrim,
    ) = switch (skin) {
      Studio.benchCarbon => (
        const <Color>[Color(0xFF141923), Color(0xFF0B0F17)],
        const Color(0x1894A3B8),
        const Color(0xFF38BDF8),
      ),
      Studio.benchCopper => (
        const <Color>[Color(0xFF4A2511), Color(0xFF2B1408)],
        const Color(0x1AF59E0B),
        const Color(0xFFF59E0B),
      ),
      Studio.benchJade => (
        const <Color>[Color(0xFF0D3B2E), Color(0xFF07241C)],
        const Color(0x2234D399),
        const Color(0xFF34D399),
      ),
      _ => (
        const <Color>[Color(0xFF1E75CB), Color(0xFF1560AC)],
        const Color(0x1CFFFFFF),
        const Color(0xFF93C5FD),
      ),
    };

    final Paint bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: bgColors,
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    final Paint grid = Paint()
      ..color = gridColor
      ..strokeWidth = 0.7;
    const double step = 18;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    if (skin == Studio.benchCarbon) {
      final Paint weave = Paint()
        ..color = const Color(0x0DFFFFFF)
        ..strokeWidth = 1.0;
      for (double x = -size.height; x <= size.width; x += 12) {
        canvas.drawLine(
          Offset(x, 0),
          Offset(x + size.height, size.height),
          weave,
        );
      }
    }

    canvas.drawLine(
      Offset.zero,
      Offset(size.width, 0),
      Paint()
        ..color = topTrim
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant EsdMatSurfacePainter oldDelegate) =>
      oldDelegate.skin != skin;
}
