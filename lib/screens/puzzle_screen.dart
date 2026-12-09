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
  final void Function(String puzzleId) onPuzzleSolved;
  final void Function(NonogramPuzzle puzzle) onOpenShowcase;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen>
    with SingleTickerProviderStateMixin {
  int _selectedPuzzleIndex = 0;
  late List<List<OreType?>> _placedGrid;
  late List<List<bool>> _markedXGrid;
  OreType? _selectedOre = OreType.ruby;

  bool _failed = false;
  bool _showFailOverlay = false;
  String _failMessage = '';
  VoxelExplosionState? _explosion;
  int? _lastPlacedRow;
  int? _lastPlacedCol;
  int _placeAnimTick = 0;

  final GlobalKey<VoxelCanvas3DState> _canvasKey =
      GlobalKey<VoxelCanvas3DState>();
  late final AnimationController _explosionController;

  NonogramPuzzle get _puzzle => widget.puzzles[_selectedPuzzleIndex];

  @override
  void initState() {
    super.initState();
    _explosionController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 950),
        )..addListener(() {
          if (_explosion == null) return;
          setState(() {
            _explosion = _explosion!.copyWith(
              progress: _explosionController.value,
            );
            if (_explosionController.value >= 0.65 && !_showFailOverlay) {
              _showFailOverlay = true;
            }
          });
        });
    _resetPuzzleState();
  }

  @override
  void dispose() {
    _explosionController.dispose();
    super.dispose();
  }

  void _resetPuzzleState() {
    final int n = _puzzle.size;
    _placedGrid = List<List<OreType?>>.generate(
      n,
      (_) => List<OreType?>.filled(n, null),
    );
    _markedXGrid = List<List<bool>>.generate(
      n,
      (_) => List<bool>.filled(n, false),
    );
    _selectedOre = _puzzle.primaryOre;
    _failed = false;
    _showFailOverlay = false;
    _failMessage = '';
    _explosion = null;
    _lastPlacedRow = null;
    _lastPlacedCol = null;
    _explosionController.reset();
  }

  int get _placedCount {
    int count = 0;
    for (final List<OreType?> row in _placedGrid) {
      for (final OreType? cell in row) {
        if (cell != null) count++;
      }
    }
    return count;
  }

  Map<OreType, int> get _remainingCounts {
    final Map<OreType, int> req = Map<OreType, int>.from(
      _puzzle.requiredOreCounts,
    );
    for (final List<OreType?> row in _placedGrid) {
      for (final OreType? cell in row) {
        if (cell != null) {
          req[cell] = ((req[cell] ?? 0) - 1).clamp(0, 999);
        }
      }
    }
    return req;
  }

  void _onCellTap(int r, int c) {
    if (_failed) return;
    if (_placedGrid[r][c] != null) return;

    // Safe 'X' barrier marker mode
    if (_selectedOre == null) {
      setState(() {
        _markedXGrid[r][c] = !_markedXGrid[r][c];
      });
      HapticFeedback.selectionClick();
      return;
    }

    final OreType attempted = _selectedOre!;
    final OreType? expected = _puzzle.solution[r][c];

    if (expected == attempted) {
      setState(() {
        _markedXGrid[r][c] = false;
        _placedGrid[r][c] = attempted;
        _lastPlacedRow = r;
        _lastPlacedCol = c;
        _placeAnimTick++;
      });
      HapticFeedback.lightImpact();

      if (_placedCount == _puzzle.totalTargetCells) {
        widget.onPuzzleSolved(_puzzle.id);
        _showSolvedDialog();
      }
    } else {
      // TNT FAIL!
      final String msg = expected == null
          ? 'Satır ${r + 1}, Sütun ${c + 1} boş olmalıydı! Blok bomba gibi patladı.'
          : 'Satır ${r + 1}, Sütun ${c + 1} için ${expected.label} yerine ${attempted.label} konuldu!';
      setState(() {
        _failed = true;
        _showFailOverlay = false;
        _failMessage = msg;
        _explosion = VoxelExplosionState.create(
          row: r,
          col: c,
          attemptedOre: attempted,
          expectedOre: expected,
          progress: 0.0,
        );
      });
      HapticFeedback.heavyImpact();
      _explosionController.forward(from: 0.0);
    }
  }

  void _applyHint() {
    if (_failed) return;
    for (int r = 0; r < _puzzle.size; r++) {
      for (int c = 0; c < _puzzle.size; c++) {
        final OreType? target = _puzzle.solution[r][c];
        if (target != null && _placedGrid[r][c] == null) {
          setState(() {
            _markedXGrid[r][c] = false;
            _placedGrid[r][c] = target;
            _lastPlacedRow = r;
            _lastPlacedCol = c;
            _placeAnimTick++;
          });
          HapticFeedback.lightImpact();
          if (_placedCount == _puzzle.totalTargetCells) {
            widget.onPuzzleSolved(_puzzle.id);
            _showSolvedDialog();
          }
          return;
        }
      }
    }
  }

  void _quickSolve() {
    if (_failed) return;
    setState(() {
      for (int r = 0; r < _puzzle.size; r++) {
        for (int c = 0; c < _puzzle.size; c++) {
          _markedXGrid[r][c] = false;
          _placedGrid[r][c] = _puzzle.solution[r][c];
        }
      }
      _placeAnimTick++;
    });
    widget.onPuzzleSolved(_puzzle.id);
    _showSolvedDialog();
  }

  void _showSolvedDialog() {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF111827),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: _puzzle.accentColor.withValues(alpha: 0.5)),
          ),
          title: Text(
            '${_puzzle.title} Çözüldü!',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                height: 180,
                width: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Glb3DViewer(assetPath: _puzzle.glbAssetPath),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${_puzzle.gemLabel} 3D Vitrine eklendi.',
                style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Kapat'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onOpenShowcase(_puzzle);
              },
              icon: const Icon(Icons.view_in_ar_rounded, size: 18),
              label: const Text('3D Vitrinde Gör'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        // Top bar: puzzle switcher + compact actions
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List<Widget>.generate(widget.puzzles.length, (
                      int idx,
                    ) {
                      final NonogramPuzzle p = widget.puzzles[idx];
                      final bool selected = idx == _selectedPuzzleIndex;
                      final bool solved = widget.solvedIds.contains(p.id);
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(p.title),
                              if (solved) ...<Widget>[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: Color(0xFF10B981),
                                ),
                              ],
                            ],
                          ),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _selectedPuzzleIndex = idx;
                              _resetPuzzleState();
                            });
                          },
                        ),
                      );
                    }),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'İpucu',
                onPressed: _applyHint,
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 20),
              ),
              IconButton(
                tooltip: 'Hızlı Çöz',
                onPressed: _quickSolve,
                icon: const Icon(Icons.bolt_rounded, size: 20),
              ),
              IconButton(
                tooltip: 'Sıfırla',
                onPressed: () => setState(_resetPuzzleState),
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
              IconButton(
                tooltip: 'Kamerayı Sıfırla',
                onPressed: () => _canvasKey.currentState?.resetCamera(),
                icon: const Icon(Icons.center_focus_strong_rounded, size: 20),
              ),
            ],
          ),
        ),

        // Expanded 3D First-Person Viewport
        Expanded(
          child: Stack(
            children: <Widget>[
              VoxelCanvas3D(
                key: _canvasKey,
                puzzle: _puzzle,
                placedGrid: _placedGrid,
                markedXGrid: _markedXGrid,
                selectedOre: _selectedOre,
                explosion: _explosion,
                lastPlacedRow: _lastPlacedRow,
                lastPlacedCol: _lastPlacedCol,
                placeAnimTick: _placeAnimTick,
                onCellTap: _onCellTap,
              ),
              if (_showFailOverlay)
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111827).withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFEF4444),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.local_fire_department_rounded,
                          color: Color(0xFFEF4444),
                          size: 44,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'PATLADI!',
                          style: TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _failMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                          ),
                          onPressed: () => setState(_resetPuzzleState),
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Tekrar Dene'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Bottom Docked Minecraft HUD & Hotbar (unobstructed 3D viewport)
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MinecraftStatusBars(
                placedCount: _placedCount,
                totalCells: _puzzle.totalTargetCells,
                alive: !_failed,
              ),
              const SizedBox(height: 6),
              MinecraftHotbar(
                selectedOre: _selectedOre,
                remainingCounts: _remainingCounts,
                onSelect: (OreType? ore) {
                  setState(() {
                    _selectedOre = ore;
                  });
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
