import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/nonogram_puzzle.dart';
import '../viewer/glb_3d_viewer.dart';
import '../viewer/voxel_canvas_3d.dart';
import '../widgets/minecraft_hud.dart';

class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    required this.puzzles,
    required this.solvedIds,
    required this.onPuzzleSolved,
    required this.onOpenShowcase,
  });

  final List<NonogramPuzzle> puzzles;
  final Set<String> solvedIds;
  final ValueChanged<String> onPuzzleSolved;
  final ValueChanged<NonogramPuzzle> onOpenShowcase;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<VoxelCanvas3DState> _canvasKey =
      GlobalKey<VoxelCanvas3DState>();

  int _puzzleIndex = 0;
  int _activeLayer = 0;
  late List<List<List<OreType?>>> _placedLayers;
  late List<List<List<bool>>> _markedLayers;
  OreType? _selectedOre;
  bool _firstPersonMode = false;

  int _placedCount = 0;
  int? _lastPlacedLayer;
  int? _lastPlacedRow;
  int? _lastPlacedCol;
  int _placeAnimTick = 0;

  bool _exploded = false;
  VoxelExplosionState? _explosion;
  late final AnimationController _explosionController;

  String? _layerUpBanner;
  Timer? _bannerTimer;

  NonogramPuzzle get _puzzle => widget.puzzles[_puzzleIndex];

  @override
  void initState() {
    super.initState();
    _explosionController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 950),
        )..addListener(() {
          if (_explosion != null) {
            setState(() {
              _explosion = _explosion!.copyWith(
                progress: _explosionController.value,
              );
            });
          }
        });
    _initPuzzleState();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _explosionController.dispose();
    super.dispose();
  }

  void _initPuzzleState() {
    final int h = _puzzle.height;
    final int s = _puzzle.size;
    _activeLayer = 0;
    _placedLayers = List<List<List<OreType?>>>.generate(
      h,
      (_) => List<List<OreType?>>.generate(
        s,
        (_) => List<OreType?>.filled(s, null),
      ),
    );
    _markedLayers = List<List<List<bool>>>.generate(
      h,
      (_) => List<List<bool>>.generate(s, (_) => List<bool>.filled(s, false)),
    );
    _selectedOre = _puzzle.primaryOreForLayer(0);
    _placedCount = 0;
    _lastPlacedLayer = null;
    _lastPlacedRow = null;
    _lastPlacedCol = null;
    _exploded = false;
    _explosion = null;
    _layerUpBanner = null;
    _explosionController.reset();
  }

  void _selectPuzzle(int index) {
    setState(() {
      _puzzleIndex = index;
      _initPuzzleState();
    });
  }

  void _onCellTap(int row, int col) {
    if (_exploded) return;
    if (_placedLayers[_activeLayer][row][col] != null) return;

    if (_selectedOre == null) {
      HapticFeedback.selectionClick();
      setState(() {
        _markedLayers[_activeLayer][row][col] =
            !_markedLayers[_activeLayer][row][col];
      });
      return;
    }

    final OreType? expected = _puzzle.layers[_activeLayer][row][col];
    if (expected == _selectedOre) {
      HapticFeedback.lightImpact();
      setState(() {
        _placedLayers[_activeLayer][row][col] = _selectedOre;
        _markedLayers[_activeLayer][row][col] = false;
        _placedCount++;
        _lastPlacedLayer = _activeLayer;
        _lastPlacedRow = row;
        _lastPlacedCol = col;
        _placeAnimTick++;
      });

      if (_puzzle.isLayerComplete(_activeLayer, _placedLayers[_activeLayer])) {
        if (_activeLayer + 1 < _puzzle.height) {
          HapticFeedback.mediumImpact();
          final int finishedLayer = _activeLayer + 1;
          final int nextLayer = _activeLayer + 2;
          setState(() {
            _activeLayer++;
            _selectedOre = _puzzle.primaryOreForLayer(_activeLayer);
            _layerUpBanner = 'Kat $finishedLayer Tamamlandı! ↑ Kat $nextLayer';
          });
          _bannerTimer?.cancel();
          _bannerTimer = Timer(const Duration(seconds: 2), () {
            if (mounted) {
              setState(() {
                _layerUpBanner = null;
              });
            }
          });
        } else {
          HapticFeedback.mediumImpact();
          _onPuzzleCompleted();
        }
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _exploded = true;
        _explosion = VoxelExplosionState.create(
          layer: _activeLayer,
          row: row,
          col: col,
          attemptedOre: _selectedOre,
          expectedOre: expected,
          progress: 0.0,
        );
      });
      _explosionController.forward(from: 0.0);
    }
  }

  void _useHint() {
    if (_exploded) return;
    final int s = _puzzle.size;
    for (int r = 0; r < s; r++) {
      for (int c = 0; c < s; c++) {
        final OreType? expected = _puzzle.layers[_activeLayer][r][c];
        if (expected != null && _placedLayers[_activeLayer][r][c] == null) {
          setState(() {
            _selectedOre = expected;
          });
          _onCellTap(r, c);
          return;
        }
      }
    }
  }

  void _quickSolve() {
    if (_exploded) return;
    final int h = _puzzle.height;
    final int s = _puzzle.size;
    int count = 0;
    setState(() {
      for (int y = 0; y < h; y++) {
        for (int r = 0; r < s; r++) {
          for (int c = 0; c < s; c++) {
            final OreType? ore = _puzzle.layers[y][r][c];
            _placedLayers[y][r][c] = ore;
            _markedLayers[y][r][c] = false;
            if (ore != null) count++;
          }
        }
      }
      _activeLayer = h - 1;
      _placedCount = count;
      _placeAnimTick++;
    });
    _onPuzzleCompleted();
  }

  void _onPuzzleCompleted() {
    widget.onPuzzleSolved(_puzzle.id);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: _puzzle.accentColor, width: 1.5),
          ),
          title: Row(
            children: <Widget>[
              Icon(Icons.auto_awesome, color: _puzzle.accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_puzzle.title} Çözüldü!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  height: 140,
                  width: 220,
                  decoration: BoxDecoration(
                    color: const Color(0xFF171A24),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _puzzle.accentColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Glb3DViewer(
                      assetPath: _puzzle.glbAssetPath,
                      autoRotate: true,
                      showWireframe: false,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${_puzzle.gemLabel} başarıyla inşa edildi! Şimdi 3D Vitrinde inceleyebilirsin.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFCBD5E1)),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _initPuzzleState();
                });
              },
              child: const Text('Tekrar Oyna'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _puzzle.accentColor,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onOpenShowcase(_puzzle);
              },
              icon: const Icon(Icons.view_in_ar_rounded),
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

  Map<OreType, int> _remainingCountsForActiveLayer() {
    final Map<OreType, int> required = _puzzle.requiredOreCountsForLayer(
      _activeLayer,
    );
    final Map<OreType, int> remaining = Map<OreType, int>.from(required);
    final int s = _puzzle.size;
    for (int r = 0; r < s; r++) {
      for (int c = 0; c < s; c++) {
        final OreType? placed = _placedLayers[_activeLayer][r][c];
        if (placed != null) {
          remaining[placed] = ((remaining[placed] ?? 0) - 1).clamp(0, 999);
        }
      }
    }
    return remaining;
  }

  String _explosionReasonText() {
    final VoxelExplosionState? exp = _explosion;
    if (exp == null) {
      return 'Yanlış cevher yerleştirildi ve TNT patladı!';
    }
    final String coords =
        'Kat ${exp.layer + 1}, Satır ${exp.row + 1}, Sütun ${exp.col + 1}';
    final String attempted = exp.attemptedOre?.label ?? 'Boş';
    final String expected = exp.expectedOre == null
        ? 'Bu hücre boş bırakılmalıydı.'
        : 'Beklenen cevher: ${exp.expectedOre!.label}.';
    return '$coords konumunda yanlış cevher ($attempted) denendi!\n$expected';
  }

  @override
  Widget build(BuildContext context) {
    final int total = _puzzle.totalTargetCells;
    final int currentLayerNum = _activeLayer + 1;
    final int totalLayers = _puzzle.height;

    return Column(
      children: <Widget>[
        // Compact Top Toolbar
        Container(
          color: const Color(0xFF0F172A),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < widget.puzzles.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(
                          widget.puzzles[i].title,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _puzzleIndex == i
                                ? Colors.black
                                : Colors.white,
                          ),
                        ),
                        selected: _puzzleIndex == i,
                        selectedColor: widget.puzzles[i].accentColor,
                        backgroundColor: const Color(0xFF1E293B),
                        onSelected: (_) => _selectPuzzle(i),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Kamera Modu',
                    onPressed: () {
                      setState(() {
                        _firstPersonMode = !_firstPersonMode;
                      });
                    },
                    icon: Icon(
                      _firstPersonMode
                          ? Icons.person_rounded
                          : Icons.visibility_rounded,
                      color: Colors.white,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ActionChip(
                    label: const Text(
                      'İpucu',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                    backgroundColor: const Color(0xFF1E293B),
                    onPressed: _useHint,
                  ),
                  const SizedBox(width: 4),
                  ActionChip(
                    label: const Text(
                      'Hızlı Çöz',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                    backgroundColor: const Color(0xFF1E293B),
                    onPressed: _quickSolve,
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Kamerayı Sıfırla',
                    onPressed: () => _canvasKey.currentState?.resetCamera(),
                    icon: const Icon(
                      Icons.center_focus_strong,
                      color: Colors.white,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Expanded 3D Viewport Stack
        Expanded(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: VoxelCanvas3D(
                  key: _canvasKey,
                  puzzle: _puzzle,
                  activeLayer: _activeLayer,
                  placedLayers: _placedLayers,
                  markedLayers: _markedLayers,
                  selectedOre: _selectedOre,
                  explosion: _explosion,
                  lastPlacedLayer: _lastPlacedLayer,
                  lastPlacedRow: _lastPlacedRow,
                  lastPlacedCol: _lastPlacedCol,
                  placeAnimTick: _placeAnimTick,
                  firstPersonMode: _firstPersonMode,
                  onCellTap: _onCellTap,
                ),
              ),

              // Top-left Kat & Camera mode badges
              Positioned(
                top: 10,
                left: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        'Kat $currentLayerNum/$totalLayers',
                        style: const TextStyle(
                          color: Color(0xFF34D399),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _firstPersonMode
                              ? const Color(0xFF38BDF8)
                              : Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        _firstPersonMode ? '1. şahıs' : '3. şahıs',
                        style: TextStyle(
                          color: _firstPersonMode
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFFCBD5E1),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Layer-up banner
              if (_layerUpBanner != null)
                Positioned(
                  top: 46,
                  left: 24,
                  right: 24,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF065F46).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF34D399),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _layerUpBanner!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),

              // Bottom-left floating WalkPad
              Positioned(
                left: 12,
                bottom: 12,
                child: MinecraftWalkPad(
                  onMove: (double forward, double strafe) {
                    _canvasKey.currentState?.setWalkInput(forward, strafe);
                  },
                ),
              ),

              // TNT Explosion overlay
              if (_exploded)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.55),
                    alignment: Alignment.center,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 28),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1B18),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFEF4444),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Text(
                            'PATLADI!',
                            style: TextStyle(
                              color: Color(0xFFEF4444),
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _explosionReasonText(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFEF4444),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              setState(() {
                                _initPuzzleState();
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text(
                              'Tekrar Dene',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Full-width Docked Bottom HUD (StatusBars + Hotbar)
        Container(
          color: const Color(0xFF0B1120),
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MinecraftStatusBars(
                  alive: !_exploded,
                  placedCount: _placedCount,
                  totalCells: total,
                ),
                const SizedBox(height: 6),
                MinecraftHotbar(
                  selectedOre: _selectedOre,
                  remainingCounts: _remainingCountsForActiveLayer(),
                  onSelect: (OreType? ore) {
                    setState(() {
                      _selectedOre = ore;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
