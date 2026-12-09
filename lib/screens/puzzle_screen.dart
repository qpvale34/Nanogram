import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';
import '../viewer/voxel_canvas_3d.dart';
import '../widgets/minecraft_hud.dart';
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

  NonogramPuzzle get activePuzzle =>
      puzzle ??
      (puzzles != null && puzzles!.isNotEmpty
          ? puzzles!.first
          : kBuiltInPuzzles.first);

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<VoxelCanvas3DState> _canvasKey =
      GlobalKey<VoxelCanvas3DState>();

  late int _layerIndex;
  OreType? _selectedOre;
  late List<bool> _confirmedLayers;
  late List<List<List<OreType?>>> _draftLayers;
  late List<List<List<bool>>> _markedLayers;
  final Set<String> _errorCells = <String>{};

  bool _workbenchOpen = true;
  bool _exploded = false;
  VoxelExplosionState? _explosion;
  late final AnimationController _explosionController;
  int _confirmAnimTick = 0;
  String _stageBanner = '';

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

  void _initPuzzleState() {
    final int h = widget.activePuzzle.height;
    final int n = widget.activePuzzle.size;
    _layerIndex = 0;
    _confirmedLayers = List<bool>.filled(h, false);
    _draftLayers = List<List<List<OreType?>>>.generate(
      h,
      (_) => List<List<OreType?>>.generate(
        n,
        (_) => List<OreType?>.filled(n, null),
      ),
    );
    _markedLayers = List<List<List<bool>>>.generate(
      h,
      (_) => List<List<bool>>.generate(n, (_) => List<bool>.filled(n, false)),
    );
    _errorCells.clear();
    _selectedOre = widget.activePuzzle.primaryOreForLayer(0);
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
    final int n = widget.activePuzzle.size;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final OreType? target = widget.activePuzzle.layers[_layerIndex][r][c];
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
    return counts;
  }

  void _selectLayer(int y) {
    setState(() {
      _layerIndex = y;
      _selectedOre = widget.activePuzzle.primaryOreForLayer(y);
      _errorCells.clear();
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
      _errorCells.remove('${r}_$c');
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
    final int n = widget.activePuzzle.size;
    setState(() {
      for (int r = 0; r < n; r++) {
        for (int c = 0; c < n; c++) {
          _draftLayers[_layerIndex][r][c] = null;
          _markedLayers[_layerIndex][r][c] = false;
        }
      }
      _errorCells.clear();
      _exploded = false;
      _explosion = null;
    });
  }

  void _confirmCurrentLayer() {
    if (_confirmedLayers[_layerIndex]) return;
    final int n = widget.activePuzzle.size;
    final List<(int, int)> mismatches = <(int, int)>[];

    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final OreType? expected = widget.activePuzzle.layers[_layerIndex][r][c];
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
        _errorCells.clear();
        _confirmAnimTick++;
        _workbenchOpen = false;
        _stageBanner =
            'Kat ${_layerIndex + 1} Onaylandı! ($_confirmedCount/${widget.activePuzzle.height})';
      });
      if (_confirmedCount == widget.activePuzzle.height) {
        _onPuzzleCompleted();
      }
    } else {
      HapticFeedback.heavyImpact();
      final (int errR, int errC) = mismatches.first;
      setState(() {
        _errorCells.clear();
        for (final (int mr, int mc) in mismatches) {
          _errorCells.add('${mr}_$mc');
        }
        _exploded = true;
        _explosion = VoxelExplosionState.create(
          layer: _layerIndex,
          row: errR,
          col: errC,
          attemptedOre: _draftLayers[_layerIndex][errR][errC],
          expectedOre: widget.activePuzzle.layers[_layerIndex][errR][errC],
          progress: 0.0,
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

    final int n = widget.activePuzzle.size;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final OreType? expected = widget.activePuzzle.layers[targetLayer][r][c];
        final OreType? actual = _draftLayers[targetLayer][r][c];
        if (expected != null && actual != expected) {
          setState(() {
            _selectedOre = expected;
            _draftLayers[targetLayer][r][c] = expected;
            _markedLayers[targetLayer][r][c] = false;
            _errorCells.remove('${r}_$c');
          });
          HapticFeedback.selectionClick();
          return;
        }
      }
    }
  }

  void _onPuzzleCompleted() {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF151A26),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
          ),
          title: Text(
            '${widget.activePuzzle.title} Tamamlandı!',
            style: const TextStyle(
              color: Color(0xFFFDE68A),
              fontWeight: FontWeight.w900,
            ),
          ),
          content: SizedBox(
            width: 280,
            height: 240,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Glb3DViewer(
                assetPath: widget.activePuzzle.glbAssetPath,
                autoRotate: true,
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                '3D Vitrinde Kal',
                style: TextStyle(color: Color(0xFF34D399)),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
              },
              child: const Text(
                'Galeriye Dön',
                style: TextStyle(color: Color(0xFF93C5FD)),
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

    return Scaffold(
      backgroundColor: const Color(0xFF10131C),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Column(
            children: <Widget>[
              // 1. Compact Top Toolbar
              Row(
                children: <Widget>[
                  IconButton(
                    tooltip: 'Geri',
                    onPressed: () => Navigator.of(context).pop(),
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 17,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.activePuzzle.title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFF8FAFC),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Text(
                      '$_confirmedCount/${widget.activePuzzle.height} Kat',
                      style: const TextStyle(
                        color: Color(0xFF34D399),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'İpucu',
                    onPressed: _useHint,
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    icon: const Icon(
                      Icons.lightbulb_rounded,
                      size: 18,
                      color: Color(0xFFFDE047),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kamerayı Sıfırla',
                    onPressed: () => _canvasKey.currentState?.resetCamera(),
                    padding: const EdgeInsets.all(6),
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    icon: const Icon(
                      Icons.center_focus_strong_rounded,
                      size: 18,
                      color: Color(0xFF93C5FD),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // 2. Main 3D Platform Viewport + Right SideLayerRail
              Expanded(
                flex: _workbenchOpen ? 5 : 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: <Widget>[
                      VoxelCanvas3D(
                        key: _canvasKey,
                        puzzle: widget.activePuzzle,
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
                          puzzle: widget.activePuzzle,
                          selectedLayer: _layerIndex,
                          confirmedLayers: _confirmedLayers,
                          draftLayers: _draftLayers,
                          onSelectLayer: _selectLayer,
                        ),
                      ),
                      if (!_workbenchOpen)
                        Positioned(
                          left: 10,
                          right: 74,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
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
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFFDE68A),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    nextUnconfirmed != -1
                                        ? 'Sonraki Kat'
                                        : 'Çalışma Masasını Aç',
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
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                padding: const EdgeInsets.all(14),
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
                                      'Kırmızı çerçeveli kutuları düzeltip tekrar onayla.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFFE2E8F0),
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        OutlinedButton(
                                          onPressed: _resetLayerAfterExplosion,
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
                                        const SizedBox(width: 8),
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
                    ],
                  ),
                ),
              ),

              if (_workbenchOpen) ...<Widget>[
                const SizedBox(height: 6),
                Expanded(
                  flex: 6,
                  child: WorkbenchBoard(
                    puzzle: widget.activePuzzle,
                    layer: _layerIndex,
                    isConfirmed: _confirmedLayers[_layerIndex],
                    draftGrid: _draftLayers[_layerIndex],
                    markedGrid: _markedLayers[_layerIndex],
                    errorCells: _errorCells,
                    onCellTap: _onCellTap,
                    onClearLayer: _clearCurrentLayer,
                    onConfirmLayer: _confirmCurrentLayer,
                    onTogglePreview: () =>
                        setState(() => _workbenchOpen = false),
                  ),
                ),
              ],

              const SizedBox(height: 6),
              MinecraftHotbar(
                selectedOre: _selectedOre,
                remainingCounts: _remainingOreCounts,
                onSelect: (OreType? ore) => setState(() => _selectedOre = ore),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
