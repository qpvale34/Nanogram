import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/voxel_canvas_3d.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/workbench_board.dart';

class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    this.puzzle,
    this.puzzles,
    this.solvedIds,
    this.onPuzzleSolved,
  });

  final NonogramPuzzle? puzzle;
  final List<NonogramPuzzle>? puzzles;
  final Set<String>? solvedIds;
  final ValueChanged<String>? onPuzzleSolved;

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

  bool _exploded = false;
  bool _showExplosionPopup = false;
  bool _puzzleCompleted = false;
  Timer? _explosionPopupTimer;
  VoxelExplosionState? _explosion;
  late final AnimationController _explosionController;
  int _confirmAnimTick = 0;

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
    _selectedOre = _activePuzzle.primaryOreForLayer(0);
    _explosionPopupTimer?.cancel();
    _exploded = false;
    _showExplosionPopup = false;
    _puzzleCompleted = false;
    _explosion = null;
  }

  @override
  void dispose() {
    _explosionPopupTimer?.cancel();
    _explosionController.dispose();
    super.dispose();
  }

  Map<OreType, int> get _remainingOreCounts {
    final counts = _activePuzzle.requiredOreCountsForLayer(_layerIndex);
    for (final row in _draftLayers[_layerIndex]) {
      for (final ore in row.whereType<OreType>()) {
        counts[ore] = counts[ore]! - 1;
      }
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

  void _onCellTap(int row, int col) {
    if (_exploded ||
        _puzzleCompleted ||
        _draftLayers[_layerIndex][row][col] != null) {
      return;
    }
    final target = _activePuzzle.layers[_layerIndex][row][col];
    if (_selectedOre != target) {
      _explode(row, col, target);
      return;
    }
    if (target == null) {
      setState(
        () => _markedLayers[_layerIndex][row][col] =
            !_markedLayers[_layerIndex][row][col],
      );
      HapticFeedback.selectionClick();
      return;
    }
    setState(() {
      _draftLayers[_layerIndex][row][col] = target;
      _markedLayers[_layerIndex][row][col] = false;
      final fullRow = _remainingOreCounts.values.every((count) => count == 0);
      if (fullRow) {
        _confirmedLayers[_layerIndex] = true;
        _confirmAnimTick++;
        if (_layerIndex + 1 < _activePuzzle.height) {
          _layerIndex++;
          _selectedOre = _activePuzzle.primaryOreForLayer(_layerIndex);
        }
      }
    });
    HapticFeedback.lightImpact();
    if (_confirmedLayers.last) _onPuzzleCompleted();
  }

  void _explode(int row, int col, OreType? target) {
    HapticFeedback.heavyImpact();
    setState(() {
      _exploded = true;
      _showExplosionPopup = false;
      _explosion = VoxelExplosionState.create(
        layer: _layerIndex,
        row: row,
        col: col,
        attemptedOre: _selectedOre,
        expectedOre: target,
        progress: 0,
        puzzleSize: _activePuzzle.size,
        puzzleDepth: _activePuzzle.depth,
      );
    });
    _explosionController.forward(from: 0);
    _explosionPopupTimer?.cancel();
    _explosionPopupTimer = Timer(const Duration(seconds: 1), () {
      if (mounted && _exploded) setState(() => _showExplosionPopup = true);
    });
  }

  void _fixAndRetry() {
    _explosionPopupTimer?.cancel();
    setState(() {
      _exploded = false;
      _showExplosionPopup = false;
      _explosion = null;
    });
  }

  void _resetLayerAfterExplosion() {
    for (final row in _draftLayers[_layerIndex]) {
      row.fillRange(0, row.length, null);
    }
    for (final row in _markedLayers[_layerIndex]) {
      row.fillRange(0, row.length, false);
    }
    _fixAndRetry();
  }

  void _useHint() {
    if (_exploded || _puzzleCompleted) return;
    for (int row = 0; row < _activePuzzle.depth; row++) {
      for (int col = 0; col < _activePuzzle.size; col++) {
        final ore = _activePuzzle.layers[_layerIndex][row][col];
        if (ore != null && _draftLayers[_layerIndex][row][col] == null) {
          _selectedOre = ore;
          _onCellTap(row, col);
          return;
        }
      }
    }
  }

  void _quickSolve() {
    if (_exploded || _puzzleCompleted) return;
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
      _explosionPopupTimer?.cancel();
      _exploded = false;
      _showExplosionPopup = false;
      _explosion = null;
      _confirmAnimTick++;
      _layerIndex = h - 1;
    });
    _onPuzzleCompleted();
  }

  String _explosionDetailText() {
    final VoxelExplosionState? exp = _explosion;
    if (exp == null) {
      return 'Yanlış cevher yerleştirildi ve TNT patladı!';
    }
    final String actualLabel = exp.attemptedOre?.label ?? 'İşaret';
    final String expectedLabel = exp.expectedOre?.label ?? 'Boş';
    return 'Kat ${exp.layer + 1}, Sütun ${exp.col + 1}: '
        'Beklenen $expectedLabel yerine $actualLabel yerleştirildi.';
  }

  void _onPuzzleCompleted() {
    widget.onPuzzleSolved?.call(_activePuzzle.id);
    setState(() {
      _puzzleCompleted = true;
    });
  }

  int? get _nextModelIndex {
    final puzzles = widget._puzzles;
    if (widget.puzzle != null) return null;
    for (int offset = 1; offset < puzzles.length; offset++) {
      final index = (_puzzleIndex + offset) % puzzles.length;
      if (!(widget.solvedIds?.contains(puzzles[index].id) ?? false)) {
        return index;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final nextModel = _nextModelIndex;
    final List<NonogramPuzzle> puzzles = widget._puzzles;

    return ColoredBox(
      color: const Color(0xFF10131C),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          child: Column(
            children: <Widget>[
              Expanded(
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
                        workbenchOpen: !_puzzleCompleted,
                        explosion: _explosion,
                        confirmAnimTick: _confirmAnimTick,
                        onPlatformCellTap: _onCellTap,
                      ),
                      if (_puzzleCompleted)
                        const Positioned.fill(child: ConfettiOverlay()),
                      if (_puzzleCompleted)
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xEE141824),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _activePuzzle.accentColor,
                                width: 1.4,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 16,
                                      color: _activePuzzle.accentColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        widget.puzzle == null &&
                                                nextModel == null
                                            ? 'Stage 1 Tamamlandı!'
                                            : '${_activePuzzle.title} Tamamlandı!',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFFFDE68A),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.end,
                                  children: <Widget>[
                                    OutlinedButton(
                                      onPressed: () =>
                                          setState(_initPuzzleState),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xFF93C5FD,
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFF3B82F6),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 5,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text(
                                        'Tekrar Oyna',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (widget.puzzle == null &&
                                        nextModel != null)
                                      ElevatedButton(
                                        onPressed: () =>
                                            _selectPuzzle(nextModel),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              _activePuzzle.accentColor,
                                          foregroundColor: Colors.black,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 5,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: const Text(
                                          'Sonraki Model',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_exploded && _showExplosionPopup)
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
                                            child: const Text('Tekrar Dene'),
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

              const SizedBox(height: 4),
              ElectronicsWorkbench(
                puzzle: _activePuzzle,
                puzzles: puzzles,
                layer: _layerIndex,
                remainingCounts: _remainingOreCounts,
                selectedOre: _selectedOre,
                onSelectOre: (ore) => setState(() => _selectedOre = ore),
                onSelectPuzzle: _selectPuzzle,
                onHint: _useHint,
                onQuickSolve: _quickSolve,
                onResetCamera: () => _canvasKey.currentState?.resetCamera(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
