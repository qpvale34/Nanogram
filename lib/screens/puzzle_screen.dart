import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';
import '../viewer/voxel_canvas_3d.dart';
import '../widgets/workbench_board.dart';

class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    this.puzzle,
    this.puzzles,
    this.solvedIds,
    this.onPuzzleSolved,
    this.onOpenShowcase,
  });

  final NonogramPuzzle? puzzle;
  final List<NonogramPuzzle>? puzzles;
  final Set<String>? solvedIds;
  final ValueChanged<String>? onPuzzleSolved;
  final ValueChanged<NonogramPuzzle>? onOpenShowcase;

  List<NonogramPuzzle> get _puzzles {
    if (puzzles != null && puzzles!.isNotEmpty) {
      return puzzles!;
    }
    return <NonogramPuzzle>[puzzle ?? kBuiltInPuzzles.first];
  }

  NonogramPuzzle get activePuzzle => puzzle ?? _puzzles.first;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<VoxelCanvas3DState> _canvasKey =
      GlobalKey<VoxelCanvas3DState>();

  int _puzzleIndex = 0;
  late int _layerIndex;
  OreType? _selectedOre;
  late List<bool> _confirmedLayers;
  late List<List<List<OreType?>>> _draftLayers;
  late List<List<List<bool>>> _markedLayers;
  final Set<int> _errorSlots = <int>{};

  bool _workbenchOpen = true;
  bool _exploded = false;
  VoxelExplosionState? _explosion;
  late final AnimationController _explosionController;
  int _confirmAnimTick = 0;
  String _stageBanner = '';

  NonogramPuzzle get _activePuzzle {
    if (widget.puzzle != null) return widget.puzzle!;
    final List<NonogramPuzzle> list = widget._puzzles;
    return list[_puzzleIndex.clamp(0, list.length - 1)];
  }

  @override
  void initState() {
    super.initState();
    _explosionController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 950),
        )..addListener(() {
          if (!mounted || _explosion == null) return;
          setState(() {
            _explosion = _explosion!.copyWith(
              progress: _explosionController.value,
            );
          });
        });

    _initPuzzleState();
  }

  @override
  void didUpdateWidget(covariant PuzzleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.puzzle != null && oldWidget.puzzle?.id != widget.puzzle!.id) {
      setState(_initPuzzleState);
    }
  }

  void _initPuzzleState() {
    final int h = _activePuzzle.height;
    final int d = _activePuzzle.depth;
    final int n = _activePuzzle.size;
    _layerIndex = 0;
    _confirmedLayers = List<bool>.filled(h, false);
    _draftLayers = List<List<List<OreType?>>>.generate(
      h,
      (_) => List<List<OreType?>>.generate(
        d,
        (_) => List<OreType?>.filled(n, null),
      ),
    );
    _markedLayers = List<List<List<bool>>>.generate(
      h,
      (_) => List<List<bool>>.generate(d, (_) => List<bool>.filled(n, false)),
    );
    _errorSlots.clear();
    _selectedOre = _activePuzzle.primaryOreForLayer(0);
    _workbenchOpen = true;
    _exploded = false;
    _explosion = null;
    _stageBanner = 'Kat 1 · Onaylanmadı';
  }

  @override
  void dispose() {
    _explosionController.dispose();
    super.dispose();
  }

  int get _confirmedCount => _confirmedLayers.where((bool c) => c).length;

  Map<OreType, int> get _remainingOreCounts {
    final Map<OreType, int> counts = <OreType, int>{};
    for (final OreType ore in OreType.values) {
      counts[ore] = 0;
    }
    final int d = _activePuzzle.depth;
    final int n = _activePuzzle.size;
    for (int r = 0; r < d; r++) {
      for (int c = 0; c < n; c++) {
        final OreType? target = _activePuzzle.layers[_layerIndex][r][c];
        if (target != null) {
          counts[target] = (counts[target] ?? 0) + 1;
        }
        final OreType? drafted = _confirmedLayers[_layerIndex]
            ? target
            : _draftLayers[_layerIndex][r][c];
        if (drafted != null) {
          counts[drafted] = (counts[drafted] ?? 0) - 1;
        }
      }
    }
    for (final OreType ore in OreType.values) {
      counts[ore] = (counts[ore] ?? 0).clamp(0, 99);
    }
    return counts;
  }

  void _selectPuzzle(int index) {
    if (index == _puzzleIndex) return;
    setState(() {
      _puzzleIndex = index;
      _initPuzzleState();
    });
  }

  void _selectLayer(int y) {
    setState(() {
      _layerIndex = y;
      _selectedOre = _activePuzzle.primaryOreForLayer(y);
      _errorSlots.clear();
      _workbenchOpen = true;
      _exploded = false;
      _explosion = null;
      _stageBanner = _confirmedLayers[y]
          ? 'Kat ${y + 1} · Onaylandı'
          : 'Kat ${y + 1} · Onaylanmadı';
    });
  }

  void _onCellTap(int r, int c) {
    if (_exploded || _confirmedLayers[_layerIndex]) return;

    setState(() {
      _errorSlots.remove(c);
      if (_selectedOre == null) {
        if (_draftLayers[_layerIndex][r][c] != null) {
          _draftLayers[_layerIndex][r][c] = null;
        } else {
          _markedLayers[_layerIndex][r][c] = !_markedLayers[_layerIndex][r][c];
        }
        HapticFeedback.selectionClick();
      } else {
        if (_draftLayers[_layerIndex][r][c] == _selectedOre) {
          _draftLayers[_layerIndex][r][c] = null;
        } else {
          _draftLayers[_layerIndex][r][c] = _selectedOre;
          _markedLayers[_layerIndex][r][c] = false;
        }
        HapticFeedback.lightImpact();
      }
    });
  }

  void _clearCurrentLayer() {
    if (_confirmedLayers[_layerIndex]) return;
    final int d = _activePuzzle.depth;
    final int n = _activePuzzle.size;
    setState(() {
      for (int r = 0; r < d; r++) {
        for (int c = 0; c < n; c++) {
          _draftLayers[_layerIndex][r][c] = null;
          _markedLayers[_layerIndex][r][c] = false;
        }
      }
      _errorSlots.clear();
      _exploded = false;
      _explosion = null;
    });
  }

  void _confirmCurrentLayer() {
    if (_confirmedLayers[_layerIndex]) return;
    final int d = _activePuzzle.depth;
    final int n = _activePuzzle.size;
    final List<(int, int)> mismatches = <(int, int)>[];

    for (int r = 0; r < d; r++) {
      for (int c = 0; c < n; c++) {
        final OreType? expected = _activePuzzle.layers[_layerIndex][r][c];
        final OreType? actual = _draftLayers[_layerIndex][r][c];
        if (actual != expected) {
          mismatches.add((r, c));
        }
      }
    }

    if (mismatches.isEmpty) {
      HapticFeedback.mediumImpact();
      setState(() {
        _confirmedLayers[_layerIndex] = true;
        _errorSlots.clear();
        _confirmAnimTick++;
        _workbenchOpen = false;
        _stageBanner =
            'Kat ${_layerIndex + 1} Onaylandı! ($_confirmedCount/${_activePuzzle.height})';
      });
      if (_confirmedCount == _activePuzzle.height) {
        _onPuzzleCompleted();
      }
    } else {
      HapticFeedback.heavyImpact();
      final (int errR, int errC) = mismatches.first;
      setState(() {
        _errorSlots.clear();
        for (final (int _, int mc) in mismatches) {
          _errorSlots.add(mc);
        }
        _exploded = true;
        _explosion = VoxelExplosionState.create(
          layer: _layerIndex,
          row: errR,
          col: errC,
          attemptedOre: _draftLayers[_layerIndex][errR][errC],
          expectedOre: _activePuzzle.layers[_layerIndex][errR][errC],
          progress: 0.0,
          puzzleSize: _activePuzzle.size,
          puzzleDepth: _activePuzzle.depth,
        );
        _stageBanner = 'Kat ${_layerIndex + 1} · ${mismatches.length} Hata!';
      });
      _explosionController.forward(from: 0.0);
    }
  }

  void _fixAndRetry() {
    setState(() {
      _exploded = false;
      _explosion = null;
      _stageBanner = 'Kat ${_layerIndex + 1} · Düzelt ve Onayla';
    });
  }

  void _resetLayerAfterExplosion() {
    _clearCurrentLayer();
    setState(() {
      _stageBanner = 'Kat ${_layerIndex + 1} · Sıfırlandı';
    });
  }

  void _useHint() {
    if (_exploded) return;
    int targetLayer = _layerIndex;
    if (_confirmedLayers[targetLayer]) {
      final int nextUnconfirmed = _confirmedLayers.indexOf(false);
      if (nextUnconfirmed == -1) return;
      targetLayer = nextUnconfirmed;
      _selectLayer(targetLayer);
    }

    final int d = _activePuzzle.depth;
    final int n = _activePuzzle.size;
    for (int r = 0; r < d; r++) {
      for (int c = 0; c < n; c++) {
        final OreType? expected = _activePuzzle.layers[targetLayer][r][c];
        final OreType? actual = _draftLayers[targetLayer][r][c];
        if (expected != null && actual != expected) {
          setState(() {
            _selectedOre = expected;
            _draftLayers[targetLayer][r][c] = expected;
            _markedLayers[targetLayer][r][c] = false;
            _errorSlots.remove(c);
          });
          HapticFeedback.selectionClick();
          return;
        }
      }
    }
  }

  void _quickSolve() {
    final int h = _activePuzzle.height;
    final int d = _activePuzzle.depth;
    final int n = _activePuzzle.size;
    setState(() {
      for (int y = 0; y < h; y++) {
        _confirmedLayers[y] = true;
        for (int r = 0; r < d; r++) {
          for (int c = 0; c < n; c++) {
            _draftLayers[y][r][c] = _activePuzzle.layers[y][r][c];
            _markedLayers[y][r][c] = false;
          }
        }
      }
      _errorSlots.clear();
      _exploded = false;
      _explosion = null;
      _workbenchOpen = false;
      _confirmAnimTick++;
      _stageBanner = '${_activePuzzle.title} Tamamlandı! ($h/$h Kat)';
    });
    _onPuzzleCompleted();
  }

  String _explosionDetailText() {
    final VoxelExplosionState? exp = _explosion;
    if (exp == null) {
      return 'Yanlış cevher yerleştirildi ve TNT patladı!';
    }
    final String actualLabel = exp.attemptedOre?.label ?? 'Boş';
    final String expectedLabel = exp.expectedOre?.label ?? 'Boş';
    final String extra = _errorSlots.length > 1
        ? ' (+${_errorSlots.length - 1} hata)'
        : '';
    return 'Kat ${exp.layer + 1}, Sütun ${exp.col + 1}: '
        'Beklenen $expectedLabel yerine $actualLabel yerleştirildi$extra.';
  }

  void _onPuzzleCompleted() {
    widget.onPuzzleSolved?.call(_activePuzzle.id);
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF151A26),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
          ),
          title: Row(
            children: <Widget>[
              Icon(
                Icons.auto_awesome_rounded,
                color: _activePuzzle.accentColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_activePuzzle.title} çözüldü!',
                  style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '${_activePuzzle.gemLabel} başarıyla inşa edildi! Şimdi 3D Vitrinde inceleyebilirsin.',
                style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 13),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 240,
                height: 190,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Glb3DViewer(
                    assetPath: _activePuzzle.glbAssetPath,
                    autoRotate: true,
                  ),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                setState(_initPuzzleState);
              },
              child: const Text(
                'Tekrar Oyna',
                style: TextStyle(color: Color(0xFF93C5FD)),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                widget.onOpenShowcase?.call(_activePuzzle);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _activePuzzle.accentColor,
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.view_in_ar_rounded, size: 17),
              label: const Text(
                '3D Vitrinde Gör',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final int nextUnconfirmed = _confirmedLayers.indexOf(false);
    final List<NonogramPuzzle> puzzles = widget._puzzles;

    return ColoredBox(
      color: const Color(0xFF10131C),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          child: Column(
            children: <Widget>[
              // 1. Compact Top Toolbar (Puzzle Switcher + Actions)
              SizedBox(
                height: 36,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List<Widget>.generate(puzzles.length, (
                            int i,
                          ) {
                            final NonogramPuzzle p = puzzles[i];
                            final bool selected = i == _puzzleIndex;
                            final bool solved =
                                widget.solvedIds?.contains(p.id) ?? false;
                            return Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: ChoiceChip(
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                padding: EdgeInsets.zero,
                                selected: selected,
                                selectedColor: p.accentColor,
                                backgroundColor: const Color(0xFF1E293B),
                                side: BorderSide(
                                  color: selected
                                      ? p.accentColor
                                      : const Color(0xFF334155),
                                ),
                                label: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    if (solved) ...<Widget>[
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 12,
                                        color: selected
                                            ? Colors.black
                                            : const Color(0xFF34D399),
                                      ),
                                      const SizedBox(width: 3),
                                    ],
                                    Text(
                                      p.title,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.black
                                            : Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                onSelected: (_) => _selectPuzzle(i),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    IconButton(
                      tooltip: 'İpucu',
                      onPressed: _useHint,
                      padding: const EdgeInsets.all(2),
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      icon: const Icon(
                        Icons.lightbulb_rounded,
                        size: 18,
                        color: Color(0xFFFDE047),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hızlı çöz',
                      onPressed: _quickSolve,
                      padding: const EdgeInsets.all(2),
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      icon: const Icon(
                        Icons.auto_fix_high_rounded,
                        size: 18,
                        color: Color(0xFF34D399),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Kamerayı Sıfırla',
                      onPressed: () => _canvasKey.currentState?.resetCamera(),
                      padding: const EdgeInsets.all(2),
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      icon: const Icon(
                        Icons.center_focus_strong_rounded,
                        size: 18,
                        color: Color(0xFF93C5FD),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),

              // 2. Main 3D Platform Viewport + Right SideLayerRail
              Expanded(
                flex: _workbenchOpen ? 71 : 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: <Widget>[
                      VoxelCanvas3D(
                        key: _canvasKey,
                        puzzle: _activePuzzle,
                        selectedLayer: _layerIndex,
                        confirmedLayers: _confirmedLayers,
                        draftLayers: _draftLayers,
                        markedLayers: _markedLayers,
                        workbenchOpen: _workbenchOpen,
                        explosion: _explosion,
                        confirmAnimTick: _confirmAnimTick,
                        onPlatformCellTap: _onCellTap,
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        bottom: 8,
                        child: SideLayerRail(
                          puzzle: _activePuzzle,
                          selectedLayer: _layerIndex,
                          confirmedLayers: _confirmedLayers,
                          draftLayers: _draftLayers,
                          onSelectLayer: _selectLayer,
                        ),
                      ),
                      if (!_workbenchOpen)
                        Positioned(
                          left: 8,
                          right: 68,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xE8141824),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFD4AF37),
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    _stageBanner,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFFDE68A),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                ElevatedButton(
                                  onPressed: () {
                                    if (nextUnconfirmed != -1) {
                                      _selectLayer(nextUnconfirmed);
                                    } else {
                                      setState(() => _workbenchOpen = true);
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF10B981),
                                    foregroundColor: const Color(0xFF052E16),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    nextUnconfirmed != -1
                                        ? 'Sonraki Kat'
                                        : 'Masayı Aç',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_exploded)
                        Positioned.fill(
                          child: Container(
                            color: const Color(0xAA1F0909),
                            child: Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(10),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1F1215),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFFEF4444),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const Text(
                                        'PATLADI!',
                                        style: TextStyle(
                                          color: Color(0xFFFCA5A5),
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _explosionDetailText(),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Color(0xFFE2E8F0),
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        alignment: WrapAlignment.center,
                                        children: <Widget>[
                                          OutlinedButton(
                                            onPressed:
                                                _resetLayerAfterExplosion,
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: const Color(
                                                0xFFFCA5A5,
                                              ),
                                              side: const BorderSide(
                                                color: Color(0xFFEF4444),
                                              ),
                                            ),
                                            child: const Text('Katı Sıfırla'),
                                          ),
                                          ElevatedButton(
                                            onPressed: _fixAndRetry,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(
                                                0xFFEF4444,
                                              ),
                                              foregroundColor: Colors.white,
                                            ),
                                            child: const Text(
                                              'Masaya Dön ve Düzelt',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              if (_workbenchOpen) ...<Widget>[
                const SizedBox(height: 4),
                Expanded(
                  flex: 29,
                  child: ElectronicsWorkbench(
                    puzzle: _activePuzzle,
                    layer: _layerIndex,
                    isConfirmed: _confirmedLayers[_layerIndex],
                    confirmedLayers: _confirmedLayers,
                    draftLayers: _draftLayers,
                    markedRow: _markedLayers[_layerIndex][0],
                    selectedOre: _selectedOre,
                    remainingCounts: _remainingOreCounts,
                    errorSlots: _errorSlots,
                    exploded: _exploded,
                    onSelectOre: (OreType? ore) =>
                        setState(() => _selectedOre = ore),
                    onSlotTap: (int c) => _onCellTap(0, c),
                    onClearLayer: _clearCurrentLayer,
                    onConfirmLayer: _confirmCurrentLayer,
                    onTogglePreview: () =>
                        setState(() => _workbenchOpen = false),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
