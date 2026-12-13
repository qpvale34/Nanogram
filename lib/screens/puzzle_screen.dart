import '../models/game_score.dart';
import '../widgets/gold_cup.dart';

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../viewer/voxel_canvas_3d.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/workbench_board.dart';

class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    this.puzzle,
    this.initialPuzzleIndex,
    this.puzzles,
    this.solvedIds,
    this.onPuzzleSolved,
    this.playerName = 'OYU',
    this.active = true,
    this.onTempo,
  });

  final String playerName;
  final bool active;
  final void Function(int stage, double speed)? onTempo;
  final NonogramPuzzle? puzzle;
  final int? initialPuzzleIndex;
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
    with TickerProviderStateMixin {
  final GlobalKey<VoxelCanvas3DState> _canvasKey =
      GlobalKey<VoxelCanvas3DState>();

  int _puzzleIndex = 0;
  Timer? _clock;
  final _elapsed = ValueNotifier<int>(0);
  int _seconds = 0,
      _errors = 0,
      _correct = 0,
      _score = 0,
      _best = 0,
      _hints = 0;
  bool _demo = false;
  String get _time =>
      "${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}";
  void _tempo() =>
      widget.onTempo?.call(_activePuzzle.stage, musicTempo(_seconds));
  void _runClock() {
    _clock?.cancel();
    if (!widget.active || _puzzleCompleted) return;
    _tempo();
    _clock = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsed.value = ++_seconds;
      if (_seconds <= 120) _tempo();
    });
  }

  Future<void> _record(String id, int score) async {
    final key = 'record:${widget.playerName}:$id';
    try {
      final prefs = await SharedPreferences.getInstance();

      final previous = prefs.getInt(key) ?? 0;
      final best = score > previous ? score : previous;
      if (mounted && _activePuzzle.id == id && _puzzleCompleted) {
        setState(() => _best = best);
      }
      if (best > previous) await prefs.setInt(key, best);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  late OreType _selectedOre;
  late List<List<OreType?>> _placed;
  (int, int)? _pendingCell;
  OreType? _pendingOre;
  late final AnimationController _placementController;
  bool _exploded = false;
  bool _showExplosionPopup = false;
  bool _puzzleCompleted = false;
  Timer? _explosionPopupTimer;
  VoxelExplosionState? _explosion;
  late final AnimationController _explosionController;

  NonogramPuzzle get _activePuzzle {
    if (widget.puzzle != null) return widget.puzzle!;
    final List<NonogramPuzzle> list = widget._puzzles;
    return list[_puzzleIndex.clamp(0, list.length - 1)];
  }

  @override
  void initState() {
    super.initState();
    final next = widget._puzzles.indexWhere(
      (p) => !(widget.solvedIds?.contains(p.id) ?? false),
    );
    if (next >= 0) _puzzleIndex = next;
    if (widget.initialPuzzleIndex != null) {
      _puzzleIndex = widget.initialPuzzleIndex!.clamp(
        0,
        widget._puzzles.length - 1,
      );
    }
    _placementController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 340),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) _resolvePlacement();
        });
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
    if (oldWidget.active != widget.active) _runClock();
    if (widget.puzzle != null && oldWidget.puzzle?.id != widget.puzzle!.id) {
      setState(_initPuzzleState);
    }
  }

  void _initPuzzleState() {
    _placementController.stop();
    _pendingCell = null;
    _pendingOre = null;
    _placed = List.generate(
      _activePuzzle.height,
      (_) => List<OreType?>.filled(_activePuzzle.size, null),
    );
    _selectedOre = _activePuzzle.primaryOre;
    _explosionPopupTimer?.cancel();
    _exploded = false;
    _showExplosionPopup = false;
    _puzzleCompleted = false;
    _seconds = _correct = _errors = _score = _best = _hints = 0;
    _demo = false;
    _elapsed.value = 0;
    _runClock();
    _explosion = null;
  }

  @override
  void dispose() {
    _elapsed.dispose();
    _clock?.cancel();
    _explosionPopupTimer?.cancel();
    _placementController.dispose();
    _explosionController.dispose();
    super.dispose();
  }

  Map<OreType, int> get _remainingOreCounts {
    final counts = _activePuzzle.requiredOreCounts;
    for (final row in _placed) {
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
        _pendingCell != null ||
        _placed[row][col] != null) {
      return;
    }
    setState(() {
      _pendingCell = (row, col);
      _pendingOre = _selectedOre;
    });
    GameFeedback.block(context);
    unawaited(GameAudio.play('placement_suspense'));
    _placementController.forward(from: 0);
  }

  void _resolvePlacement() {
    final cell = _pendingCell;
    final ore = _pendingOre;
    if (cell == null || ore == null) return;
    final (row, col) = cell;
    final target = _activePuzzle.layers[row].single[col];
    _pendingCell = null;
    _pendingOre = null;
    if (target != ore) {
      _errors++;
      _explode(row, col, ore, target);
      return;
    }
    setState(() {
      _correct++;
      _placed[row][col] = ore;
    });
    unawaited(GameAudio.play('snap'));
    if (GameSettingsScope.of(context).hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    if (_remainingOreCounts.values.every((n) => n == 0)) _onPuzzleCompleted();
  }

  void _explode(int row, int col, OreType ore, OreType? target) {
    unawaited(GameAudio.play('fail_explosion'));
    if (GameSettingsScope.of(context).hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
    setState(() {
      _exploded = true;
      _showExplosionPopup = false;
      _explosion = VoxelExplosionState.create(
        layer: row,
        row: 0,
        col: col,
        attemptedOre: ore,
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

  void _useHint() {
    if (_exploded || _puzzleCompleted || _pendingCell != null) return;
    for (int y = 0; y < _activePuzzle.height; y++) {
      for (int c = 0; c < _activePuzzle.size; c++) {
        final ore = _activePuzzle.layers[y].single[c];
        if (ore != null && _placed[y][c] == null) {
          _selectedOre = ore;
          _hints++;
          _onCellTap(y, c);
          return;
        }
      }
    }
  }

  void _quickSolve() {
    if (_exploded || _puzzleCompleted || _pendingCell != null) return;
    _demo = true;
    _placed = [for (final slice in _activePuzzle.layers) List.of(slice.single)];
    _onPuzzleCompleted();
  }

  String _explosionDetailText() {
    final VoxelExplosionState? exp = _explosion;
    if (exp == null) {
      return 'Yanlış cevher yerleştirildi ve TNT patladı!';
    }
    final String actualLabel = exp.attemptedOre?.label ?? 'İşaret';
    final String expectedLabel = exp.expectedOre?.label ?? 'Boş';
    return 'Seçilen: $actualLabel · Beklenen: $expectedLabel';
  }

  void _onPuzzleCompleted() {
    _clock?.cancel();
    _score = _demo
        ? 0
        : gameScore(
            correct: _correct,
            errors: _errors,
            seconds: _seconds,
            hints: _hints,
          );
    _best = _score;
    unawaited(_record(_activePuzzle.id, _score));
    unawaited(GameAudio.play('win_chimes'));
    widget.onPuzzleSolved?.call(_activePuzzle.id);
    setState(() {
      _puzzleCompleted = true;
    });
  }

  String get _completionTitle {
    if (widget.puzzle != null) return '${_activePuzzle.title} Tamamlandı!';
    final stage = _activePuzzle.stage;
    final complete = widget._puzzles
        .where((p) => p.stage == stage)
        .every(
          (p) =>
              p.id == _activePuzzle.id ||
              (widget.solvedIds?.contains(p.id) ?? false),
        );
    if (_nextModelIndex == null) return 'Tüm Stage’ler Tamamlandı!';
    return complete
        ? 'Stage $stage Tamamlandı!'
        : '${_activePuzzle.title} Tamamlandı!';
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
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _placementController,
                          builder: (context, child) => VoxelCanvas3D(
                            key: _canvasKey,
                            puzzle: _activePuzzle,
                            placed: _placed,
                            pendingCell: _pendingCell,
                            pendingOre: _pendingOre,
                            placementProgress: _placementController.value,
                            completed: _puzzleCompleted,
                            explosion: _explosion,
                            onPlatformCellTap: _onCellTap,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: IgnorePointer(
                          child: Chip(
                            avatar: const Icon(Icons.timer_outlined, size: 16),
                            label: ValueListenableBuilder<int>(
                              valueListenable: _elapsed,
                              builder: (context, value, child) => Text(
                                _time,
                                key: const ValueKey('elapsed_time'),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_puzzleCompleted &&
                          widget.puzzle == null &&
                          nextModel == null &&
                          widget._puzzles.length == kBuiltInPuzzles.length)
                        const Positioned.fill(
                          bottom: 126,
                          child: IgnorePointer(
                            child: Center(
                              child: FractionallySizedBox(
                                widthFactor: 0.7,
                                heightFactor: 0.85,
                                child: GoldCup(),
                              ),
                            ),
                          ),
                        ),
                      if (_puzzleCompleted &&
                          !MediaQuery.disableAnimationsOf(context))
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
                                        _completionTitle,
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
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Senin skorun: $_score   •   En yüksek skor: $_best',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$_time  ·  $_correct doğru  ·  $_errors hata${_demo ? "  ·  Hızlı çözüm" : ""}',
                                  style: const TextStyle(fontSize: 12),
                                ),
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
                remainingCounts: _remainingOreCounts,
                selectedOre: _selectedOre,
                onSelectOre: (ore) {
                  GameFeedback.block(context);
                  unawaited(GameAudio.play('ore_select'));
                  setState(() => _selectedOre = ore);
                },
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
