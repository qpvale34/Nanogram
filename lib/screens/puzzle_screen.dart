import '../l10n/language.dart';
import '../free/free_model.dart';
import '../widgets/new_blocks.dart';
import '../viewer/glb_3d_viewer.dart' show TrophyThumbnail;
import '../widgets/stage_controls.dart';
import '../models/game_score.dart';
import '../models/puzzle_checkpoint.dart';
import '../widgets/gold_cup.dart';
import '../widgets/placement_result.dart';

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
    this.onStageChanged,
    this.showCup = false,
    this.onLiftCup,
    this.onHideCup,
    this.checkpoint,
    this.onCheckpoint,
    this.savedRuns = const {},
    this.onRunChanged,
    this.onUnlockStage,
    this.premium = false,
    this.hard = false,
  });

  final String playerName;
  final bool active;
  final ValueChanged<int>? onStageChanged;
  final bool showCup;
  final VoidCallback? onLiftCup;
  final VoidCallback? onHideCup;
  final NonogramPuzzle? puzzle;
  final int? initialPuzzleIndex;
  final List<NonogramPuzzle>? puzzles;
  final Set<String>? solvedIds;
  final ValueChanged<String>? onPuzzleSolved;
  final String? checkpoint;
  final Map<String, String> savedRuns;
  final void Function(String id, String? data)? onRunChanged;
  final ValueChanged<String?>? onCheckpoint;
  final Future<bool> Function(int)? onUnlockStage;
  final bool premium, hard;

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
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final GlobalKey<VoxelCanvas3DState> _canvasKey =
      GlobalKey<VoxelCanvas3DState>();

  final _slots = <String, String>{};
  bool _menuOpen = false;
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
  bool _asking = false;
  CupScore? _cupScore;
  String? _cupModel;

  bool _won(NonogramPuzzle p) => widget.solvedIds?.contains(p.id) ?? false;
  bool _eligible(NonogramPuzzle p) =>
      widget.puzzle != null || canStartModel(widget._puzzles, p, _won);
  bool _isLocked(NonogramPuzzle puzzle) =>
      !_eligible(puzzle) || (puzzle.stage > 1 && !widget.premium);

  void _runClock() {
    _clock?.cancel();
    if (_asking ||
        _menuOpen ||
        widget.showCup ||
        !widget.active ||
        _exploded ||
        _puzzleCompleted ||
        _isLocked(_activePuzzle)) {
      return;
    }
    widget.onStageChanged?.call(_activePuzzle.stage);
    _clock = Timer.periodic(const Duration(seconds: 1), (timer) {
      _elapsed.value = ++_seconds;
    });
  }

  Future<void> _record(String id, int score) async {
    final key =
        '${_activePuzzle.classic ? 'classic_' : ''}record:${widget.playerName}:$id';
    try {
      final prefs = await SharedPreferences.getInstance();

      final previous = prefs.getInt(key) ?? 0;
      final best = score > previous ? score : previous;
      if (mounted &&
          ((_activePuzzle.id == id && _puzzleCompleted) || _cupModel == id)) {
        setState(() => _best = best);
      }
      if (best > previous) await prefs.setInt(key, best);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  OreType? _selectedOre;
  late List<List<OreType?>> _placed;
  (int, int)? _pendingCell;
  OreType? _pendingOre;
  late final AnimationController _placementController;
  bool _exploded = false;
  bool _resetOnMiss = false;
  bool _showExplosionPopup = false;
  bool _puzzleCompleted = false;
  final _blast = BlastSequence();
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
    WidgetsBinding.instance.addObserver(this);
    _slots.addAll(widget.savedRuns);
    final activeId = PuzzleCheckpoint.extractPuzzleId(widget.checkpoint);
    if (activeId != null && widget.checkpoint != null) {
      _slots[activeId] = widget.checkpoint!;
    }
    final next = widget._puzzles.indexWhere(
      (p) => !(widget.solvedIds?.contains(p.id) ?? false) && !_isLocked(p),
    );
    if (next >= 0) _puzzleIndex = next;
    if (widget.initialPuzzleIndex != null) {
      final clamped = widget.initialPuzzleIndex!.clamp(
        0,
        widget._puzzles.length - 1,
      );
      if (!_isLocked(widget._puzzles[clamped])) {
        _puzzleIndex = clamped;
      }
    }
    if (widget.puzzle == null && activeId != null) {
      final savedIndex = widget._puzzles.indexWhere((p) => p.id == activeId);
      if (savedIndex >= 0 && !_isLocked(widget._puzzles[savedIndex])) {
        _puzzleIndex = savedIndex;
      }
    }
    _placementController =
        AnimationController(vsync: this, duration: placementDuration)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _resolvePlacement();
          });
    _explosionController =
        AnimationController(vsync: this, duration: blastDuration)
          ..addListener(() {
            if (!mounted || _explosion == null) return;
            setState(() {
              _explosion = _explosion!.copyWith(
                progress: _explosionController.value,
              );
            });
          });

    _initPuzzleState(restoreCheckpoint: true);
    _notifyNewBlocks();
    if (_isLocked(_activePuzzle)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_requestUnlockForActivePuzzle());
      });
    }
  }

  Future<bool> _askStage(NonogramPuzzle puzzle) async {
    if (_asking || !_eligible(puzzle)) return false;
    _asking = true;
    _clock?.cancel();
    try {
      final unlocked = await widget.onUnlockStage?.call(puzzle.stage) ?? false;
      if (!mounted || !unlocked) return false;
      return widget.premium;
    } finally {
      _asking = false;
      if (mounted) _runClock();
    }
  }

  Future<void> _requestUnlockForActivePuzzle() async {
    final unlocked = await _askStage(_activePuzzle);
    if (!mounted) return;
    if (unlocked) {
      setState(() => _initPuzzleState(restoreCheckpoint: true));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveCheckpoint();
    }
  }

  @override
  void didUpdateWidget(covariant PuzzleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showCup != widget.showCup) {
      if (!widget.showCup) {
        _cupScore = null;
        _cupModel = null;
      }
      _runClock();
    }
    if (oldWidget.active != widget.active) {
      if (!widget.active) _saveCheckpoint();
      _runClock();
    }
    if (oldWidget.premium != widget.premium) {
      if (_isLocked(_activePuzzle)) _saveCheckpoint(expiring: true);
      _runClock();
    }
    if (widget.puzzle != null && oldWidget.puzzle?.id != widget.puzzle!.id) {
      if (_isLocked(widget.puzzle!)) {
        unawaited(_requestUnlockForActivePuzzle());
      } else {
        setState(() => _initPuzzleState(restoreCheckpoint: true));
      }
    }
  }

  void _initPuzzleState({bool restoreCheckpoint = false}) {
    _placementController.stop();
    _pendingCell = null;
    _pendingOre = null;
    _placed = _emptyBoard();
    _selectedOre = null;
    _blast.cancel();
    _exploded = false;
    _showExplosionPopup = false;
    _puzzleCompleted = false;
    _seconds = _correct = _errors = _score = _best = _hints = 0;
    _demo = false;
    _elapsed.value = 0;
    _explosion = null;

    if (restoreCheckpoint && !_isLocked(_activePuzzle)) {
      final restored = PuzzleCheckpoint.tryDecode(
        _slots[_activePuzzle.id],
        _activePuzzle,
      );
      if (restored != null) {
        _placed = restored.placed;
        _seconds = restored.seconds;
        _errors = restored.errors;
        _correct = restored.correct;
        _hints = restored.hints;
        _elapsed.value = _seconds;
      }
    } else if (!restoreCheckpoint) {
      _writeCheckpoint(null);
    }
    _runClock();
  }

  List<List<OreType?>> _emptyBoard() {
    final board = List.generate(
      _activePuzzle.height,
      (_) => List<OreType?>.filled(_activePuzzle.size, null),
    );
    for (final (y, x) in _activePuzzle.initialCrosses) {
      board[y][x] = crossMark;
    }
    return board;
  }

  void _writeCheckpoint(String? data) {
    final id = _activePuzzle.id;
    if (data == null) {
      _slots.remove(id);
    } else {
      _slots[id] = data;
    }
    widget.onRunChanged?.call(id, data);
    widget.onCheckpoint?.call(data);
  }

  void _saveCheckpoint({bool expiring = false}) {
    if (_puzzleCompleted || _demo || (!expiring && _isLocked(_activePuzzle))) {
      return;
    }
    // A paused ticker may not finish the placement before the app is closed.
    final cell = _pendingCell;
    final miss =
        cell != null && !_activePuzzle.accepts(cell.$1, cell.$2, _pendingOre);
    final reset = (miss || _exploded) && _resetOnMiss;
    _writeCheckpoint(
      PuzzleCheckpoint(
        puzzleId: _activePuzzle.id,
        placed: reset ? _emptyBoard() : _placed,
        seconds: _seconds,
        errors: _errors + (miss ? 1 : 0),
        correct: reset ? 0 : _correct,
        hints: _hints,
      ).encode(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _elapsed.dispose();
    _clock?.cancel();
    _blast.cancel();
    _placementController.dispose();
    _explosionController.dispose();
    super.dispose();
  }

  Map<OreType, int> get _remainingOreCounts {
    final counts = _activePuzzle.requiredOreCounts;
    for (final row in _placed) {
      for (final ore in row.whereType<OreType>()) {
        if (ore != crossMark) counts[ore] = counts[ore]! - 1;
      }
    }
    return counts;
  }

  void _notifyNewBlocks() {
    final puzzle = _activePuzzle;
    if (puzzle.classic ||
        widget.puzzle != null ||
        puzzle.stage < 4 ||
        _isLocked(puzzle)) {
      return;
    }
    announceBlocks(
      context,
      player: widget.playerName,
      hex: false,
      initial: nanogramOres.take(5).map((o) => (o, BlockShape.cube)),
      tools: nanogramOres.map((o) => (o, BlockShape.cube)),
      restored:
          _correct > 0 ||
          _seconds > 0 ||
          (widget.solvedIds?.contains(puzzle.id) ?? false),
      visible: () =>
          widget.active &&
          _activePuzzle == puzzle &&
          !widget.showCup &&
          !_puzzleCompleted,
      pause: _pauseMenu,
      resume: _resumeMenu,
    );
  }

  Future<void> _selectPuzzle(int index) async {
    widget.onHideCup?.call();
    if (index == _puzzleIndex) return;
    final target = widget._puzzles[index];
    if (!_eligible(target)) return;
    if (_isLocked(target) && !await _askStage(target)) return;
    if (!mounted) return;
    _saveCheckpoint();
    setState(() {
      _puzzleIndex = index;
      _initPuzzleState(restoreCheckpoint: true);
    });
    _saveCheckpoint();
    _notifyNewBlocks();
  }

  void _paintCells(List<(int, int)> cells) {
    final ore = _selectedOre;
    if (ore == null || _exploded || _puzzleCompleted || _pendingCell != null) {
      return;
    }
    final edits = <int, List<OreType?>>{};
    final total = _activePuzzle.totalTargetCells;
    (int, int)? miss;
    for (final (row, col) in cells) {
      if (_placed[row][col] != null) continue;
      if (!_activePuzzle.accepts(row, col, ore)) {
        miss = (row, col);
        break;
      }
      edits.putIfAbsent(row, () => List.of(_placed[row]))[col] = ore;
      if (ore != crossMark) _correct++;
      if (_correct == total) break;
    }
    if (edits.isNotEmpty) {
      setState(() {
        _placed = List.of(_placed);
        edits.forEach((row, values) => _placed[row] = values);
      });
      GameFeedback.stroke(context);
      if (_correct == total) {
        _onPuzzleCompleted();
        return;
      }
      _saveCheckpoint();
    }
    if (miss != null) _onCellTap(miss.$1, miss.$2);
  }

  void _onCellTap(int row, int col) {
    if (_exploded ||
        _selectedOre == null ||
        _puzzleCompleted ||
        _pendingCell != null ||
        _placed[row][col] != null) {
      return;
    }
    if (_selectedOre == crossMark &&
        _activePuzzle.accepts(row, col, crossMark)) {
      _paintCells([(row, col)]);
      return;
    }
    setState(() {
      _pendingCell = (row, col);
      _resetOnMiss = widget.hard;
      _pendingOre = _selectedOre;
    });
    GameFeedback.beginPlacement(context);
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
    if (!_activePuzzle.accepts(row, col, ore)) {
      _clock?.cancel();
      _errors++;
      _explode(row, col, ore, target);
      _saveCheckpoint();
      return;
    }
    setState(() {
      if (ore != crossMark) _correct++;
      // A new board identity invalidates the renderer's static geometry.
      _placed = List.of(_placed)..[row] = (List.of(_placed[row])..[col] = ore);
    });
    GameFeedback.confirmPlacement(context);
    if (_remainingOreCounts.values.every((n) => n == 0)) {
      _onPuzzleCompleted();
    } else {
      _saveCheckpoint();
    }
  }

  void _explode(int row, int col, OreType ore, OreType? target) {
    GameFeedback.rejectPlacement(context);
    setState(() {
      _exploded = true;
      if (_resetOnMiss) {
        _correct = 0;
        _placed = _emptyBoard();
      }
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
    _blast.start(
      onRetryReady: () => setState(() => _showExplosionPopup = true),
    );
  }

  void _fixAndRetry() {
    _blast.cancel();
    setState(() {
      _exploded = false;
      _showExplosionPopup = false;
      _explosion = null;
    });
    _runClock();
  }

  void _pauseMenu() {
    _menuOpen = true;
    _clock?.cancel();
  }

  void _resumeMenu() {
    if (!mounted) return;
    _menuOpen = false;
    _runClock();
  }

  Future<void> _restart(int index) async {
    _pauseMenu();
    final puzzle = widget._puzzles[index];
    final active = index == _puzzleIndex;
    final label = active
        ? context.tr('Sıfırdan başla', 'Start over')
        : context.tr('Kaydı sil', 'Delete save');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: Text(
          puzzle.classic
              ? context.tr(
                  'Bulmaca ilerlemesi silinecek. Rekorlar ve ödüller korunacak.',
                  'Delete puzzle progress? Your high scores and awards will be kept.',
                )
              : context.tr(
                  '${puzzle.title} ilerlemesi silinecek. Rekorlar ve ödüller korunacak.',
                  'Delete progress for ${context.localized(puzzle.title)}? Your high scores and awards will be kept.',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('Vazgeç', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed == true) {
      if (active) {
        widget.onHideCup?.call();
        setState(_initPuzzleState);
        _saveCheckpoint();
      } else {
        _slots.remove(puzzle.id);
        widget.onRunChanged?.call(puzzle.id, null);
      }
    }
    _resumeMenu();
  }

  Future<void> _library() async {
    _pauseMenu();
    _saveCheckpoint();
    final puzzles = widget._puzzles;
    final result = await showModalBottomSheet<({int index, bool delete})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .72,
          child: Column(
            children: [
              Text(
                context.tr('Aşamalar ve kayıtlar', 'Stages and saves'),
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: puzzles.length,
                  itemBuilder: (context, i) {
                    final p = puzzles[i];
                    final saved = PuzzleCheckpoint.tryDecode(_slots[p.id], p);
                    final eligible = _eligible(p);
                    final locked = _isLocked(p);
                    final won = widget.solvedIds?.contains(p.id) ?? false;
                    final progress = saved != null
                        ? '${saved.correct}/${p.totalTargetCells} ${context.tr("blok", "blocks")} · ${gameTime(saved.seconds)}'
                        : won
                        ? context.tr('Tamamlandı', 'Completed')
                        : context.tr('Başlanmadı', 'Not started');
                    final stage = puzzles.where(
                      (item) => item.stage == p.stage,
                    );
                    return Column(
                      children: [
                        if (i == 0 || puzzles[i - 1].stage != p.stage)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: StageHeading(
                              stage: p.stage,
                              locked: locked,
                              completed: stage.where(_won).length,
                              total: stage.length,
                            ),
                          ),
                        ListTile(
                          enabled: eligible,
                          key: ValueKey('nano_model_${p.id}'),
                          selected: i == _puzzleIndex,
                          leading: SizedBox.square(
                            dimension: 48,
                            child: locked
                                ? const Icon(Icons.lock_outline)
                                : p.classic
                                ? const Icon(Icons.grid_on_rounded)
                                : TrophyThumbnail(assetPath: p.glbAssetPath),
                          ),
                          title: Text(
                            p.classic && !won
                                ? '${context.tr('Bulmaca', 'Puzzle')} ${i + 1} · ${p.size}×${p.size}'
                                : context.localized(p.title),
                          ),
                          subtitle: Text(
                            !eligible
                                ? context.tr(
                                    'Önceki modeli tamamla',
                                    'Complete the previous model',
                                  )
                                : locked
                                ? context.tr(
                                    'Video ile aç',
                                    'Unlock with video',
                                  )
                                : progress,
                          ),
                          trailing: saved != null && !locked
                              ? IconButton(
                                  tooltip: context.tr(
                                    'Kaydı sil',
                                    'Delete save',
                                  ),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => Navigator.pop(ctx, (
                                    index: i,
                                    delete: true,
                                  )),
                                )
                              : won
                              ? const Icon(
                                  Icons.check_circle,
                                  color: Colors.amber,
                                )
                              : null,
                          onTap: () =>
                              Navigator.pop(ctx, (index: i, delete: false)),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (result != null) {
      if (result.delete) return _restart(result.index);
      await _selectPuzzle(result.index);
    }
    _resumeMenu();
  }

  void _quickSolve() {
    _resumeMenu();
    if (widget.showCup ||
        _exploded ||
        _puzzleCompleted ||
        _pendingCell != null) {
      return;
    }
    _demo = true;
    _placed = [for (final slice in _activePuzzle.layers) List.of(slice.single)];
    _onPuzzleCompleted();
  }

  String _explosionDetailText() {
    final VoxelExplosionState? exp = _explosion;
    if (exp == null) return context.tr('Yanlış cevher!', 'Wrong ore!');
    final actual = _activePuzzle.classic && exp.attemptedOre == crossMark
        ? 'X'
        : exp.attemptedOre == null
        ? context.tr('İşaret', 'Mark')
        : context.localized(exp.attemptedOre!.label);
    final expected = exp.expectedOre == null
        ? context.tr('Boş', 'Empty')
        : context.localized(exp.expectedOre!.label);
    return context.tr(
      'Seçilen: $actual · Beklenen: $expected',
      'Selected: $actual · Expected: $expected',
    );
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
    _writeCheckpoint(null);
    widget.onPuzzleSolved?.call(_activePuzzle.id);
    setState(() => _puzzleCompleted = true);
  }

  void _liftCup() {
    if (!_puzzleCompleted || !widget._puzzles.every(_won)) return;
    final best = _best;
    widget.onLiftCup!();
    _cupModel = _activePuzzle.id;
    _cupScore = (
      score: _score,
      seconds: _seconds,
      correct: _correct,
      errors: _errors,
      demo: _demo,
    );
    _slots.clear();
    setState(() {
      _puzzleIndex = 0;
      _initPuzzleState();
      _best = best;
      _clock?.cancel();
    });
  }

  String get _completionTitle {
    final title = context.tr(
      '${_activePuzzle.title} Tamamlandı!',
      '${context.localized(_activePuzzle.title)} complete!',
    );
    if (widget.puzzle != null) return title;
    final stage = _activePuzzle.stage;
    final complete = widget._puzzles
        .where((p) => p.stage == stage)
        .every(
          (p) =>
              p.id == _activePuzzle.id ||
              (widget.solvedIds?.contains(p.id) ?? false),
        );
    return complete
        ? context.tr('Stage $stage Tamamlandı!', 'Stage $stage complete!')
        : title;
  }

  int? get _nextModelIndex {
    final puzzles = widget._puzzles;
    if (widget.puzzle != null) return null;
    for (int offset = 1; offset < puzzles.length; offset++) {
      final index = (_puzzleIndex + offset) % puzzles.length;
      if (!_won(puzzles[index]) && _eligible(puzzles[index])) {
        return index;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLocked(_activePuzzle)) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              onPressed: () => _askStage(_activePuzzle),
              child: Text(context.tr('Video ile aç', 'Unlock with video')),
            ),
            if (widget.puzzle == null)
              TextButton(
                onPressed: () => _selectPuzzle(0),
                child: Text(context.tr('İlk aşamaya dön', 'Return to Stage 1')),
              ),
          ],
        ),
      );
    }
    final nextModel = _nextModelIndex;
    final canLift =
        _puzzleCompleted &&
        widget.onLiftCup != null &&
        widget._puzzles.every(_won);
    final List<NonogramPuzzle> puzzles = widget._puzzles;

    return PlacementResult(
      busy: _pendingCell != null || _exploded,
      showRetry: _showExplosionPopup,
      reset: _resetOnMiss,
      detail: _showExplosionPopup ? _explosionDetailText() : '',
      onRetry: _fixAndRetry,
      child: ColoredBox(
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
                        if (widget.showCup && widget.active)
                          const Positioned.fill(child: GoldCup())
                        else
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
                                onStroke:
                                    _selectedOre == null ||
                                        _puzzleCompleted ||
                                        !GameSettingsScope.of(context).swipeFill
                                    ? null
                                    : _paintCells,
                              ),
                            ),
                          ),
                        StageTimer(_elapsed),

                        if ((_puzzleCompleted || _cupScore != null) &&
                            !MediaQuery.disableAnimationsOf(context))
                          const Positioned.fill(child: ConfettiOverlay()),
                        if (widget.showCup && _cupScore != null)
                          StageResult.cup(
                            context,
                            result: _cupScore!,
                            hex: false,
                            classic: _activePuzzle.classic,
                            best: _best,
                            onReplay: widget.onHideCup!,
                            onStages: () {
                              widget.onHideCup!();
                              _library();
                            },
                          )
                        else if (_puzzleCompleted)
                          StageResult(
                            title: _completionTitle,
                            score: _score,
                            best: _best,
                            seconds: _seconds,
                            correct: _correct,
                            errors: _errors,
                            demo: _demo,
                            accent: _activePuzzle.accentColor,
                            onReplay: () {
                              widget.onHideCup?.call();
                              setState(_initPuzzleState);
                            },
                            nextKey: canLift
                                ? const ValueKey('lift_cup')
                                : null,
                            nextLabel: canLift
                                ? context.tr('Kupayı Kaldır', 'Lift the Cup')
                                : nextModel != null &&
                                      _isLocked(puzzles[nextModel])
                                ? context.tr(
                                    'Video ile aç',
                                    'Unlock with video',
                                  )
                                : nextModel == null
                                ? context.tr('Aşamalar', 'Stages')
                                : context.tr('Sonraki Model', 'Next model'),
                            onNext: canLift
                                ? _liftCup
                                : widget.puzzle == null && nextModel != null
                                ? () => _selectPuzzle(nextModel)
                                : widget.puzzle == null
                                ? _library
                                : null,
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 4),
                if (!widget.showCup)
                  ElectronicsWorkbench(
                    classic: _activePuzzle.classic,
                    puzzle: _activePuzzle,
                    puzzles: puzzles,
                    remainingCounts: _remainingOreCounts,
                    selectedOre: _selectedOre,
                    onSelectOre: (ore) {
                      GameFeedback.block(context);
                      unawaited(GameAudio.play('ore_select'));
                      setState(() => _selectedOre = ore);
                      _saveCheckpoint();
                    },
                    canAdvance:
                        _puzzleIndex + 1 < puzzles.length &&
                        _eligible(puzzles[_puzzleIndex + 1]),
                    onSelectPuzzle: _selectPuzzle,
                    onLibrary: _library,
                    onRestart: () => _restart(_puzzleIndex),
                    onOpened: _pauseMenu,
                    onCanceled: _resumeMenu,
                    onQuickSolve: _quickSolve,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
