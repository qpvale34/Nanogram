import '../screens/shop_screen.dart';
import '../services/studio_shop.dart';
import '../widgets/studio_art.dart';

import 'dart:async';

import '../widgets/stage_controls.dart';

import '../widgets/placement_result.dart';
import '../widgets/game_app_bar.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/workbench_board.dart';
import '../widgets/bench_tools.dart';
import '../widgets/gold_cup.dart';
import '../widgets/new_blocks.dart';
import 'blueprints.dart';
import 'free_mesh.dart';
import 'free_model.dart';
import 'free_store.dart';
import '../l10n/language.dart';
import 'free_view.dart';

const _ice = Color(0xff68e7ff);
const _deep = Color(0xff071424);

class FreeScreen extends StatefulWidget {
  const FreeScreen({
    super.key,
    required this.player,
    this.onStageChanged,
    this.suspended = false,
    this.fresh = false,
    this.hard = false,
    this.premium = false,
    this.onUnlockStage,
  });
  final bool fresh, premium, hard;
  final Future<bool> Function(int)? onUnlockStage;
  final ValueChanged<int>? onStageChanged;
  final bool suspended;
  final String player;
  @override
  State<FreeScreen> createState() => _FreeScreenState();
}

class _FreeScreenState extends State<FreeScreen> with WidgetsBindingObserver {
  late final _store = FreeStore(widget.player);
  final _camera = GlobalKey<FreeViewState>();
  final _scroll = ScrollController();
  bool _rotating = false;
  final _runs = <String, HexRun>{};
  HexRun get run => _runs[model.id]!;
  int get _index => blueprints.indexOf(model);
  int get _stage => _index ~/ 3 + 1;
  bool get _wonAll => blueprints.every((b) => _runs[b.id]!.won);
  bool _hasCup = false;
  CupScore? _cupScore;
  int _cupPoints = 0;
  int _cupBest = 0;
  int _stageOf(Blueprint b) => blueprints.indexOf(b) ~/ 3 + 1;
  bool _paid(Blueprint b) => !widget.premium && _stageOf(b) > 1;
  bool _unlocked(Blueprint b) => !_paid(b) && _eligible(b);
  Future<void> _chooseModel(Blueprint b) async {
    if (!_eligible(b)) return;
    if (_paid(b)) {
      final stage = _stageOf(b);
      _stopClock();
      final ok = await widget.onUnlockStage?.call(stage) ?? false;
      if (!mounted) return;
      if (!ok) {
        _startClock();
        return;
      }
      if (!widget.premium) {
        _startClock();
        return;
      }
    }
    if (b != model) {
      _open(b);
    } else {
      _startClock();
    }
  }

  bool _eligible(Blueprint b) =>
      canStartModel(blueprints, b, (m) => _runs[m.id]!.won);

  Blueprint? get _next {
    for (int step = 1; step < blueprints.length; step++) {
      final b = blueprints[(_index + step) % blueprints.length];
      if (!_runs[b.id]!.won && _eligible(b)) return b;
    }
    return null;
  }

  final _elapsed = ValueNotifier<int>(0);
  Timer? _clock;
  bool _paused = false, _modal = false, _showCup = false;
  void _startClock() {
    _clock?.cancel();
    _clock = null;
    if (_current == null ||
        widget.suspended ||
        _paused ||
        _modal ||
        _busy ||
        _paid(model)) {
      return;
    }
    _elapsed.value = run.seconds;
    widget.onStageChanged?.call(_stage);
    if (complete || _showCup) return;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsed.value = ++run.seconds;
      if (run.seconds % 15 == 0) _track(_save());
    });
  }

  Future<void> _save() => _store.save(
    model,
    placed,
    seconds: run.seconds,
    errors: run.errors,
    demo: run.demo,
  );

  void _stopClock() {
    if (_clock == null) return;
    _clock!.cancel();
    _clock = null;
    if (!complete) {
      unawaited(
        _save().catchError((Object _) {
          if (mounted) setState(() => _saveFailed = true);
        }),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_paused == (state != AppLifecycleState.resumed)) return;
    setState(() => _paused = state != AppLifecycleState.resumed);
    if (_paused) {
      _stopClock();
    } else {
      _startClock();
    }
  }

  void _toggleCup() {
    if (!complete && !_showCup) {
      _stopClock();
    }
    setState(() {
      _showCup = !_showCup;
      _cupScore = null;
      _celebrate = false;
    });
    _startClock();
  }

  void _pauseMenu() {
    if (_modal) return;
    setState(() => _modal = true);
    _stopClock();
  }

  void _resumeMenu() {
    if (!mounted || !_modal) return;
    setState(() => _modal = false);
    _startClock();
  }

  Future<void> _pauseFor(Future<void> Function() show) async {
    _pauseMenu();
    try {
      await show();
    } finally {
      _resumeMenu();
    }
  }

  Blueprint? _current;
  Blueprint get model => _current!;
  Set<Cell> get placed => run.placed;
  bool get complete => placed.length == model.cells.length;
  bool _celebrate = false, _loadFailed = false, _saveFailed = false;
  int _revision = 0;
  String? _message;
  Tool? _selected;
  List<Tool> _tools = [];
  Map<Tool, int> _counts = {};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didUpdateWidget(FreeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.premium == oldWidget.premium &&
        widget.suspended == oldWidget.suspended) {
      return;
    }
    if (_current == null) return;
    if (widget.suspended || _paid(model)) {
      _stopClock();
    } else {
      _startClock();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopClock();
    _placementTimer?.cancel();
    _blast.cancel();
    _elapsed.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final progress = await _store.loadRuns(blueprints);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('free_player', widget.player);
      final last = await _store.lastModel();
      _hasCup = await _store.hasCup();
      _cupPoints =
          await _store.cupScore() ?? progress[blueprints.last.id]?.best ?? 0;
      if (!mounted) return;
      _runs.addAll(progress);
      if (_wonAll) {
        _cupPoints = progress[blueprints.last.id]!.score;
        await _store.finishCampaign(blueprints, score: _cupPoints);
        if (!mounted) return;
        _hasCup = true;
        _resetRuns();
        _open(blueprints.first);
        return;
      }
      final saved = blueprints.where((m) => m.id == last).firstOrNull;
      if (widget.fresh) {
        final first = blueprints.first;
        _runs[first.id]!.restart();
        _open(first);
        _track(_save());
      } else {
        _open(saved != null && _unlocked(saved) ? saved : blueprints.first);
      }
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _track(Future<void> operation) {
    final revision = ++_revision;
    if (_saveFailed) setState(() => _saveFailed = false);
    operation.then(
      (_) {},
      onError: (Object error) {
        if (mounted && revision == _revision) {
          setState(() {
            _saveFailed = true;
          });
        }
      },
    );
  }

  void _updateTools() {
    _counts = {};
    for (final e in model.cells.entries) {
      if (!placed.contains(e.key)) {
        _counts.update(e.value.tool, (v) => v + 1, ifAbsent: () => 1);
      }
    }
  }

  void _open(Blueprint next) {
    if (!_unlocked(next)) return;
    final resuming = _current == null;
    final changed = _current != next;
    _stopClock();
    _showCup = false;
    _cupScore = null;

    setState(() {
      _rotating = false;
      _current = next;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _celebrate = false;
      _message = null;
      _tools = next.cells.values.map((p) => p.tool).toSet().toList();
      _selected = null;
      _updateTools();
    });
    _camera.currentState?.orient();
    _track(_store.select(next));
    if (changed) {
      announceBlocks(
        context,
        player: widget.player,
        hex: true,
        tools: _tools,
        initial: blueprints.first.cells.values.map((piece) => piece.tool),
        restored: resuming || run.won || placed.isNotEmpty || run.seconds > 0,
        visible: () => _current == next && !_paused && !_busy && !_showCup,
        pause: _pauseMenu,
        resume: _resumeMenu,
      );
    }
    _startClock();
  }

  Cell? _pendingCell, _explodingCell;
  Timer? _placementTimer;
  final _blast = BlastSequence();
  bool _retryVisible = false;
  bool get _busy => _pendingCell != null || _explodingCell != null;

  void _explode(Cell cell) {
    setState(() {
      _pendingCell = null;
      _explodingCell = cell;
      if (widget.hard) {
        run.placed = {};
        _updateTools();
      }
    });
    GameFeedback.rejectPlacement(context);
    _blast.start(onRetryReady: () => setState(() => _retryVisible = true));
  }

  String get _missDetail {
    final expected = model.cells[_explodingCell]!.tool;
    String label(Tool t) =>
        '${context.localized(t.$1.label)} · ${context.localized(t.$2.label)}';
    return context.tr(
      'Seçilen: ${label(_selected!)}\nBeklenen: ${label(expected)}',
      'Selected: ${label(_selected!)}\nExpected: ${label(expected)}',
    );
  }

  void _retry() {
    setState(() {
      _explodingCell = null;
      _retryVisible = false;
    });
    _startClock();
  }

  void _paintCells(List<Cell> cells) {
    if (_selected == null || complete || _busy) return;
    final hits = <Cell>[];
    Cell? miss;
    for (final cell in cells) {
      if (placed.contains(cell)) continue;
      if (model.cells[cell]!.tool != _selected) {
        miss = cell;
        break;
      }
      hits.add(cell);
    }
    if (hits.isNotEmpty) {
      GameFeedback.stroke(context);
      _finishMove(hits);
    }
    if (miss != null) _tap(miss);
  }

  void _tap(Cell cell) {
    if (complete || _busy) return;
    if (_selected == null) {
      setState(
        () => _message = context.tr(
          'Önce tepsiden bir blok seç.',
          'Select a block from the tray first.',
        ),
      );
      return;
    }
    if (placed.contains(cell)) {
      setState(
        () => _message = context.tr(
          'Bu yuva dolu. Modeli çevirebilirsin.',
          'This slot is full. You can rotate the model.',
        ),
      );
      return;
    }
    final wrong = model.cells[cell]!.tool != _selected;
    setState(() {
      _pendingCell = cell;
      _message = null;
    });
    GameFeedback.beginPlacement(context);
    if (wrong) {
      _clock?.cancel();
      _clock = null;
      run.errors++;
      // Persist the penalty now. Clear visible blocks when the blast starts.
      _track(
        _store.save(
          model,
          widget.hard ? <Cell>{} : placed,
          seconds: run.seconds,
          errors: run.errors,
        ),
      );
    }
    _placementTimer = Timer(placementDuration, () {
      if (wrong) {
        _explode(cell);
      } else {
        _confirm(cell);
      }
    });
  }

  void _quickSolve() {
    _resumeMenu();
    if (_busy || complete || _showCup) return;
    _finishMove(null);
  }

  void _confirm(Cell cell) {
    GameFeedback.confirmPlacement(context);
    _finishMove([cell]);
  }

  void _resetRuns() {
    for (final r in _runs.values) {
      r.legacyWin = false;
      r.restart();
    }
  }

  void _finishMove(List<Cell>? cells) {
    setState(() {
      _pendingCell = null;
      if (cells == null) {
        run.demo = true;
        run.placed = model.cells.keys.toSet();
      } else {
        run.placed = {...placed, ...cells};
      }
      _message = null;
      _updateTools();
      _celebrate = complete;
      if (complete) {
        run.legacyWin = true;
        if (!run.demo) {
          run.best = math.max(run.score, run.best ?? 0);
        }
        _startClock();
      }
    });
    if (complete) GameAudio.play('win_chimes');
    if (!complete && _clock == null) _startClock();
    _track(_save());
  }

  void _liftCup() {
    if (complete && _wonAll) {
      GameFeedback.block(context);
      final result = (
        score: run.score,
        seconds: run.seconds,
        correct: placed.length,
        errors: run.errors,
        demo: run.demo,
      );
      _cupBest = run.best ?? 0;
      _cupPoints = result.score;
      _track(_store.finishCampaign(blueprints, score: _cupPoints));
      _resetRuns();
      _open(blueprints.first);
      _clock?.cancel();
      _clock = null;
      setState(() {
        _hasCup = _showCup = _celebrate = true;
        _cupScore = result;
      });
    }
  }

  Future<void> _erase(Blueprint? target, {bool restart = false}) async {
    final all = target == null;
    final label = restart
        ? context.tr('Sıfırdan başla', 'Start over')
        : all
        ? context.tr('Tüm kayıtları sil', 'Delete all saves')
        : context.tr('Kaydı sil', 'Delete save');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: Text(
          all
              ? context.tr(
                  '${widget.player} için tüm Hekzagram 3D kayıtları, rekorları ve kupa silinecek.',
                  'All Hekzagram 3D saves, records, and the trophy for ${widget.player} will be deleted.',
                )
              : context.tr(
                  '${context.localized(target.title)} ilerlemesi silinecek. Rekorlar ve ödüller korunacak.',
                  '${context.localized(target.title)} progress will be deleted. Records and rewards will be kept.',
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
    if (!mounted || ok != true) return;
    try {
      if (all) {
        await _store.clear(blueprints);
        _hasCup = false;
      } else {
        await _store.delete(target);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('Kayıt silinemedi.', 'Could not delete save.'),
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      if (all) {
        for (final b in blueprints) {
          _runs[b.id] = HexRun();
        }
      } else {
        _runs[target.id]!.restart();
      }
    });
    if (all) {
      _open(blueprints.first);
    } else if (target == model) {
      _open(_unlocked(model) ? model : blueprints.first);
    }
  }

  Future<void> _library() async {
    GameFeedback.button(context);
    Future<void> Function()? after;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _deep,
      builder: (ctx) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .82,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Text(
                '${widget.player} · Hekzagram 3D',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  '${_runs.values.where((r) => r.won).length}/${blueprints.length} yapı  ·  ${_runs.values.fold<int>(0, (n, r) => n + (r.best ?? 0))} puan',
                  '${_runs.values.where((r) => r.won).length}/${blueprints.length} structures  ·  ${_runs.values.fold<int>(0, (n, r) => n + (r.best ?? 0))} pts',
                ),
                style: const TextStyle(color: _ice),
              ),
              Text(
                context.tr(
                  'Doğru +100   ·   Hata −50   ·   Saniye −2',
                  'Correct +100   ·   Error −50   ·   Second −2',
                ),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              for (int i = 0; i < blueprints.length; i += 3) ...[
                StageHeading(
                  stage: i ~/ 3 + 1,
                  locked: !_unlocked(blueprints[i]),
                  completed: blueprints
                      .skip(i)
                      .take(3)
                      .where((b) => _runs[b.id]!.won)
                      .length,
                  total: 3,
                ),
                for (final b in blueprints.skip(i).take(3))
                  ListTile(
                    key: ValueKey('hex_model_${b.id}'),
                    enabled: _eligible(b),
                    contentPadding: EdgeInsets.zero,
                    leading: SizedBox(
                      width: 52,
                      height: 52,
                      child: !_unlocked(b)
                          ? const Icon(Icons.lock_outline)
                          : Builder(
                              builder: (context) => GlbMeshIcon(
                                mesh: FreeMesh.load(b).then((m) => m.full),
                                zoom: 1.55,
                              ),
                            ),
                    ),
                    title: Text(
                      context.localized(b.title),
                      style: TextStyle(
                        color: b == model ? _ice : null,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      !_eligible(b)
                          ? context.tr(
                              'Önceki modeli tamamla',
                              'Complete the previous model',
                            )
                          : _paid(b)
                          ? context.tr('Video ile aç', 'Unlock with video')
                          : context.tr(
                              '${_runs[b.id]!.placed.length}/${b.cells.length} blok${_runs[b.id]!.best == null ? "" : " · ${_runs[b.id]!.best} puan"}',
                              '${_runs[b.id]!.placed.length}/${b.cells.length} blocks${_runs[b.id]!.best == null ? "" : " · ${_runs[b.id]!.best} pts"}',
                            ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      if (b != model) {
                        after = () => _chooseModel(b);
                      } else if (_showCup) {
                        _toggleCup();
                      }
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_runs[b.id]!.won)
                          const Icon(
                            Icons.check_circle,
                            color: Colors.amber,
                            size: 20,
                          ),
                        if (_unlocked(b) && _runs[b.id]!.placed.isNotEmpty)
                          IconButton(
                            tooltip: context.tr('Kaydı sil', 'Delete save'),
                            onPressed: () {
                              after = () => _erase(b);
                              Navigator.pop(ctx);
                            },
                            icon: const Icon(Icons.delete_outline),
                          ),
                      ],
                    ),
                  ),
              ],
              const Divider(),
              TextButton.icon(
                onPressed:
                    _runs.values.any(
                      (r) =>
                          r.placed.isNotEmpty ||
                          r.won ||
                          r.errors > 0 ||
                          r.seconds > 0,
                    )
                    ? () {
                        after = () => _erase(null);
                        Navigator.pop(ctx);
                      }
                    : null,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: Text(
                  context.tr(
                    'Tüm Hekzagram 3D kayıtlarını sil',
                    'Delete all Hekzagram 3D saves',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && after != null) await after!();
  }

  Widget _result(Color accent) {
    final next = _next;
    final newStage =
        next != null && blueprints.indexOf(next) ~/ 3 > _index ~/ 3;
    return StageResult(
      title: _wonAll || newStage
          ? context.tr('Stage $_stage tamamlandı!', 'Stage $_stage complete!')
          : context.tr('Yapı tamamlandı!', 'Structure complete!'),
      score: run.best == null && !run.demo ? null : run.score,
      demo: run.demo,
      best: run.best ?? 0,
      correct: placed.length,
      errors: run.errors,
      seconds: run.seconds,
      accent: accent,
      replayKey: const ValueKey('hex_replay'),
      nextKey: _wonAll
          ? const ValueKey('lift_cup')
          : const ValueKey('hex_next'),
      onReplay: () {
        run.restart();
        _open(model);
        _track(_save());
      },
      onNext: _wonAll
          ? _liftCup
          : () => next == null
                ? _pauseFor(_library)
                : _pauseFor(() => _chooseModel(next)),
      nextLabel: _wonAll
          ? context.tr('Kupayı Kaldır', 'Lift the Cup')
          : next == null
          ? context.tr('Aşamalar', 'Stages')
          : _paid(next)
          ? context.tr('Video ile aç', 'Unlock with video')
          : newStage
          ? context.tr('Sonraki Stage', 'Next Stage')
          : context.tr('Sonraki Model', 'Next Model'),
    );
  }

  Widget _preview() => FutureBuilder<FreeMesh>(
    key: ValueKey(model),
    future: FreeMesh.load(model),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return const SizedBox(width: 80, height: 68);
      final mesh = snapshot.requireData.full;
      return HoldModelPreview(
        key: const ValueKey('trophy_preview_hold'),
        thumbnail: Semantics(
          label: context.tr(
            'Örnek modeli görmek için basılı tut',
            'Hold to view the sample model',
          ),
          image: true,
          child: SizedBox(
            width: 80,
            height: 68,
            child: GlbMeshIcon(mesh: Future.value(mesh), zoom: 1.85),
          ),
        ),
        buildViewer: () => Glb3DViewer.fromMesh(
          mesh: mesh,
          autoRotate: GameSettingsScope.of(context).autoRotatePreview,
          frontPreview: true,
          initialZoom: Glb3DViewer.maxZoom,
        ),
      );
    },
  );

  Widget _toolbar() {
    final prev = _index > 0 ? blueprints[_index - 1] : null;
    final next = _index + 1 < blueprints.length ? blueprints[_index + 1] : null;
    return Row(
      children: [
        Expanded(
          child: StageSelector(
            stage: _stage,
            level: _index % 3 + 1,
            title: model.title,
            previous: prev == null || !_eligible(prev)
                ? null
                : () => _pauseFor(() => _chooseModel(prev)),
            next: next == null || !_eligible(next)
                ? null
                : () => _pauseFor(() => _chooseModel(next)),
          ),
        ),
        _preview(),
        const SwipeFillButton(),
        BenchTools(
          onOpened: _pauseMenu,
          onCanceled: _resumeMenu,
          onLibrary: () => _pauseFor(_library),
          onRestart: () => _pauseFor(() => _erase(model, restart: true)),
          onResetView: () {
            GameFeedback.button(context);
            setState(() => _rotating = false);
            _camera.currentState?.resetCamera();
            _resumeMenu();
          },
          onQuickSolve: _quickSolve,
        ),
      ],
    );
  }

  GameAppBar _header() => GameAppBar(
    title: 'Hekzagram 3D',
    player: widget.player,
    solved: _runs.values.where((r) => r.won).length,
    total: blueprints.length,
    onShop: () => _pauseFor(() => ShopScreen.open(context)),
    onHome: () => Navigator.of(context).maybePop(),
    trophyAction: _current != null && _hasCup
        ? IconButton(
            key: const ValueKey('hex_cup'),
            tooltip: _showCup
                ? context.tr('Yapıyı göster', 'Show structure')
                : context.tr('Altın kupam', 'My golden trophy'),
            onPressed: _toggleCup,
            icon: Icon(
              _showCup ? Icons.view_in_ar : Icons.emoji_events,
              color: Colors.amber,
            ),
          )
        : null,
  );

  @override
  Widget build(BuildContext context) {
    if (_current == null) {
      return Scaffold(
        appBar: _header(),
        body: Center(
          child: _loadFailed
              ? TextButton(
                  onPressed: () {
                    setState(() => _loadFailed = false);
                    _load();
                  },
                  child: Text(
                    context.tr('Kayıtları yeniden yükle', 'Reload saves'),
                  ),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    if (_paid(model)) {
      return Scaffold(
        appBar: _header(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: () => _chooseModel(model),
                child: Text(context.tr('Video ile aç', 'Unlock with video')),
              ),
              TextButton(
                onPressed: () => _chooseModel(blueprints.first),
                child: Text(context.tr('İlk aşamaya dön', 'Return to Stage 1')),
              ),
            ],
          ),
        ),
      );
    }
    final accent = GameSettingsScope.of(context).accent.color;
    return PopScope(
      canPop: _pendingCell == null,
      child: PlacementResult(
        busy: _busy,
        showRetry: _retryVisible,
        detail: _retryVisible ? _missDetail : '',
        reset: widget.hard,
        onRetry: _retry,
        child: Scaffold(
          backgroundColor: _deep,
          appBar: _header(),
          body: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, c) {
                final compact = c.maxHeight < 510;
                return Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              gradient: RadialGradient(
                                colors: [Color(0xff193c53), _deep],
                                radius: .69,
                              ),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (!_showCup &&
                                    StudioScope.current(context) !=
                                        Studio.classic)
                                  RepaintBoundary(
                                    child: CustomPaint(
                                      painter: StudioArt(
                                        StudioScope.current(context),
                                      ),
                                    ),
                                  ),
                                if (_showCup)
                                  GoldCup(
                                    player: widget.player,
                                    hex: true,
                                    score: _cupPoints,
                                  )
                                else
                                  FreeView(
                                    key: _camera,
                                    model: model,
                                    placed: placed,
                                    tool: _selected,
                                    onCell: _tap,
                                    onStroke:
                                        complete ||
                                            !GameSettingsScope.of(context)
                                                .swipeFill
                                        ? null
                                        : _paintCells,
                                    rotating: _rotating && !_paused && !_modal,
                                    pendingCell: _pendingCell,
                                    explodingCell: _explodingCell,
                                  ),
                                if (_celebrate &&
                                    !GameSettingsScope.of(context)
                                        .reducedMotion)
                                  const ConfettiOverlay(),

                                StageTimer(_elapsed),
                                if (_saveFailed)
                                  Positioned(
                                    bottom: 8,
                                    left: 8,
                                    child: IconButton.filledTonal(
                                      tooltip: context.tr(
                                        'Yeniden kaydet',
                                        'Save again',
                                      ),
                                      icon: const Icon(
                                        Icons.sync_problem,
                                        color: Colors.orange,
                                      ),
                                      onPressed: () => _track(_save()),
                                    ),
                                  ),
                                if (!_showCup)
                                  RotationButton(
                                    rotating: _rotating,
                                    onTap: () =>
                                        setState(() => _rotating = !_rotating),
                                  ),
                                if (_showCup && _cupScore != null)
                                  StageResult.cup(
                                    context,
                                    result: _cupScore!,
                                    hex: true,
                                    best: _cupBest,
                                    onReplay: _toggleCup,
                                    onStages: () {
                                      _toggleCup();
                                      _pauseFor(_library);
                                    },
                                  )
                                else if (complete)
                                  _result(accent)
                                else if (!_showCup && _message != null)
                                  Positioned(
                                    bottom: 12,
                                    left: 8,
                                    right: 8,
                                    child: IgnorePointer(
                                      child: Center(
                                        child: Chip(label: Text(_message!)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!_showCup)
                      CustomPaint(
                        key: const ValueKey('workbench'),
                        painter: EsdMatSurfacePainter(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _toolbar(),
                              if (!complete && !_showCup) ...[
                                const SizedBox(height: 2),
                                SizedBox(
                                  height: compact ? 54 : 60,
                                  child: ListView.builder(
                                    key: const ValueKey('free_tray'),
                                    controller: _scroll,
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    itemExtent: compact ? 56 : 62,
                                    itemCount: _tools.length,
                                    itemBuilder: (context, index) {
                                      final tool = _tools[index];
                                      final (ore, shape) = tool;
                                      final count = _counts[tool] ?? 0;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        child: Opacity(
                                          opacity: count == 0 ? 0.48 : 1,
                                          child: MoldedOreTray(
                                            trayKey: ValueKey(
                                              'free_piece_${ore.name}_${shape.name}',
                                            ),
                                            puzzleId: 'robot',
                                            ore: ore,
                                            label:
                                                '${context.localized(ore.label)} · ${context.localized(shape.label)}',
                                            selected: tool == _selected,
                                            icon: GlbMeshIcon(
                                              mesh: FreeMesh.icon(tool),
                                              zoom: 1.45,
                                            ),
                                            onTap: () {
                                              GameFeedback.block(context);
                                              GameAudio.play('ore_select');
                                              setState(() {
                                                _selected = tool;
                                                _message = null;
                                              });
                                            },
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
