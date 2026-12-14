import 'dart:async';

import 'package:flutter/services.dart';

import '../widgets/placement_result.dart';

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
import '../models/game_score.dart';
import 'hex_cup.dart';
import 'blueprints.dart';
import 'free_mesh.dart';
import 'free_model.dart';
import 'free_store.dart';
import 'free_view.dart';

const _ice = Color(0xff68e7ff);
const _deep = Color(0xff071424);

class FreeScreen extends StatefulWidget {
  const FreeScreen({
    super.key,
    required this.player,
    this.onTempo,
    this.fresh = false,
    this.hard = false,
    this.premium = false,
    this.onRequestPremium,
  });
  final bool fresh, premium, hard;
  final Future<bool> Function()? onRequestPremium;
  final void Function(int, double)? onTempo;
  final String player;
  @override
  State<FreeScreen> createState() => _FreeScreenState();
}

class _FreeScreenState extends State<FreeScreen> with WidgetsBindingObserver {
  late final _store = FreeStore(widget.player);
  final _camera = GlobalKey<FreeViewState>();
  final _scroll = ScrollController();
  final _random = math.Random();
  final _history = <Cell>[];
  final _runs = <String, HexRun>{};
  HexRun get run => _runs[model.id]!;
  int get _index => blueprints.indexOf(model);
  int get _stage => _index ~/ 3 + 1;
  bool get _wonAll => _premium && blueprints.every((b) => _runs[b.id]!.won);
  late bool _premium = widget.premium;
  bool _paid(Blueprint b) => !_premium && blueprints.indexOf(b) >= 3;
  bool _unlocked(Blueprint b) => !_paid(b) && _eligible(b);
  Future<void> _chooseModel(Blueprint b) async {
    if (_paid(b)) {
      final ok = await widget.onRequestPremium?.call() ?? false;
      if (!mounted || !ok) return;
      setState(() => _premium = true);
    }
    if (b != model && _eligible(b)) _open(b);
  }

  bool _eligible(Blueprint b) {
    final past = _runs[b.id]!;
    return past.won ||
        past.placed.isNotEmpty ||
        blueprints
            .take(blueprints.indexOf(b) ~/ 3 * 3)
            .every((p) => _runs[p.id]!.won);
  }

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
    if (_current == null || _paused || _modal || _missInProgress) return;
    _elapsed.value = run.seconds;
    widget.onTempo?.call(_stage, complete ? 1 : musicTempo(run.seconds));
    if (complete || _showCup) return;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsed.value = ++run.seconds;
      if (run.seconds <= 120) {
        widget.onTempo?.call(_stage, musicTempo(run.seconds));
      }
      if (run.seconds % 15 == 0) _track(_save());
    });
  }

  Future<void> _save() =>
      _store.save(model, placed, seconds: run.seconds, errors: run.errors);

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
    _paused = state != AppLifecycleState.resumed;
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
    setState(() => _showCup = !_showCup);
    _startClock();
  }

  Future<void> _pauseFor(Future<void> Function() show) async {
    _modal = true;
    _stopClock();
    try {
      await show();
    } finally {
      _modal = false;
      if (mounted) _startClock();
    }
  }

  Blueprint? _current;
  Blueprint get model => _current!;
  Set<Cell> get placed => run.placed;
  bool get complete => placed.length == model.cells.length;
  bool _celebrate = false,
      _loadFailed = false,
      _saving = false,
      _saveFailed = false;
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
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopClock();
    _missTimer?.cancel();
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
      if (!mounted) return;
      _runs.addAll(progress);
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
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    operation.then(
      (_) {
        if (mounted && revision == _revision) setState(() => _saving = false);
      },
      onError: (Object error) {
        if (mounted && revision == _revision) {
          setState(() {
            _saving = false;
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
    _stopClock();
    _showCup = false;

    setState(() {
      _current = next;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _celebrate = false;
      _message = null;
      _history.clear();
      _tools = next.cells.values.map((p) => p.tool).toSet().toList();
      _selected = null;
      _updateTools();
    });
    _camera.currentState?.orient();
    _track(_store.select(next));
    _startClock();
  }

  void _shuffle() {
    GameFeedback.button(context);
    final choices = blueprints
        .where((b) => b != model && _unlocked(b))
        .toList();
    final unfinished = choices.where((b) => !_runs[b.id]!.won).toList();
    final pool = unfinished.isEmpty ? choices : unfinished;
    _open(pool[_random.nextInt(pool.length)]);
  }

  Cell? _pendingCell, _explodingCell;
  Timer? _missTimer;
  bool _retryVisible = false;
  bool get _missInProgress => _pendingCell != null || _explodingCell != null;

  void _miss(Cell cell) {
    _clock?.cancel();
    _clock = null;
    setState(() {
      _message = null;
      _pendingCell = cell;
    });
    GameFeedback.block(context);
    GameAudio.play('placement_suspense');
    // Persist the penalty before the animation so leaving the app cannot undo it.
    run.errors++;
    _track(
      _store.save(
        model,
        widget.hard ? <Cell>{} : placed,
        seconds: run.seconds,
        errors: run.errors,
      ),
    );
    _missTimer = Timer(placementDuration, () {
      if (!mounted) return;
      setState(() {
        _pendingCell = null;
        _explodingCell = cell;
        if (widget.hard) {
          _history.clear();
          run.placed = {};
          _updateTools();
        }
      });
      GameAudio.play('fail_explosion');
      if (GameSettingsScope.of(context).hapticsEnabled) {
        HapticFeedback.heavyImpact();
      }
      _missTimer = Timer(retryDelay, () {
        if (mounted) setState(() => _retryVisible = true);
      });
    });
  }

  String get _missDetail {
    final expected = model.cells[_explodingCell]!.tool;
    String label(Tool t) => '${t.$1.label} · ${t.$2.label}';
    return 'Seçilen: ${label(_selected!)}\nBeklenen: ${label(expected)}';
  }

  void _retry() {
    setState(() {
      _explodingCell = null;
      _retryVisible = false;
    });
    _startClock();
  }

  void _tap(Cell cell) {
    if (complete || _missInProgress) return;
    if (_selected == null) {
      setState(() => _message = 'Önce tepsiden bir blok seç.');
      return;
    }
    if (placed.contains(cell)) {
      setState(() => _message = 'Bu yuva dolu. Modeli çevirebilirsin.');
      return;
    }
    if (model.cells[cell]!.tool != _selected) {
      _miss(cell);
      return;
    }
    GameFeedback.block(context);
    setState(() {
      _history.add(cell);
      run.placed = {...placed, cell};
      _message = null;
      _updateTools();
      _celebrate = complete;
      if (complete) {
        final earned = !_wonAll;
        run.best = math.max(run.score, run.best ?? 0);
        _showCup = earned && _wonAll;
        _startClock();
      }
    });
    GameAudio.play(complete ? 'win_chimes' : 'snap');
    _track(_save());
  }

  void _undo() {
    if (_history.isEmpty) return;
    final cell = _history.removeLast();
    setState(() {
      run.placed = {...placed}..remove(cell);

      _celebrate = false;
      _message = null;
      _updateTools();
    });
    _track(_save());
  }

  Future<void> _erase(Blueprint? target, {bool restart = false}) async {
    final all = target == null;
    final label = restart
        ? 'Sıfırdan başla'
        : all
        ? 'Tüm kayıtları sil'
        : 'Kaydı sil';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: Text(
          all
              ? '${widget.player} için tüm Hekzagram 3D kayıtları, rekorları ve kupa silinecek.'
              : '${target.title} ilerlemesi silinecek. Rekorlar ve ödüller korunacak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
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
      } else {
        await _store.delete(target);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Kayıt silinemedi.')));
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
                '${_runs.values.where((r) => r.won).length}/${blueprints.length} yapı  ·  ${_runs.values.fold<int>(0, (n, r) => n + (r.best ?? 0))} puan',
                style: const TextStyle(color: _ice),
              ),
              const Text(
                'Doğru +100   ·   Hata −50   ·   Saniye −2',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              for (int i = 0; i < blueprints.length; i += 3) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 4),
                  child: Row(
                    children: [
                      Text(
                        'Stage ${i ~/ 3 + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _ice,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${blueprints.skip(i).take(3).where((b) => _runs[b.id]!.won).length}/3',
                      ),
                    ],
                  ),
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
                          : GlbMeshIcon(
                              mesh: FreeMesh.load(b).then((m) => m.full),
                              zoom: 1.55,
                            ),
                    ),
                    title: Text(
                      b.title,
                      style: TextStyle(
                        color: b == model ? _ice : null,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      !_eligible(b)
                          ? 'Önceki aşamayı tamamla'
                          : _paid(b)
                          ? 'Premium ile aç'
                          : '${_runs[b.id]!.placed.length}/${b.cells.length} blok${_runs[b.id]!.best == null ? "" : " · ${_runs[b.id]!.best} puan"}',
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
                        if (_runs[b.id]!.placed.isNotEmpty)
                          IconButton(
                            tooltip: 'Kaydı sil',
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
                label: const Text('Tüm Hekzagram 3D kayıtlarını sil'),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && after != null) await after!();
  }

  Widget _stats() => ValueListenableBuilder<int>(
    valueListenable: _elapsed,
    builder: (context, seconds, _) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 5),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            const Icon(Icons.timer_outlined, size: 15, color: _ice),
            const SizedBox(width: 4),
            Text(
              "${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}",
              key: const ValueKey('hex_time'),
            ),
            const SizedBox(width: 16),
            Text(
              'Stage $_stage · ${_index % 3 + 1}/3',
              style: const TextStyle(color: _ice, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 16),
            Text('${run.errors} hata'),
            const SizedBox(width: 16),
            Text(
              run.legacyWin && complete && run.best == null
                  ? 'Tamamlandı'
                  : '${run.score} puan',
              style: const TextStyle(
                color: Colors.amber,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _result() {
    final next = _next;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _wonAll
              ? 'Hekzagram 3D · Altın Kupa'
              : next != null && blueprints.indexOf(next) ~/ 3 > _index ~/ 3
              ? 'Stage $_stage tamamlandı!'
              : 'Yapı tamamlandı!',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        if (run.best != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Senin skorun: ${run.score}   •   En yüksek skor: ${run.best}',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton(
              key: const ValueKey('hex_replay'),
              onPressed: () {
                run.restart();
                _open(model);
                _track(_save());
              },
              child: const Text(
                'Tekrar Oyna',
                style: TextStyle(color: Colors.white),
              ),
            ),
            FilledButton(
              key: const ValueKey('hex_next'),
              onPressed: () => next == null
                  ? _pauseFor(_library)
                  : _pauseFor(() => _chooseModel(next)),
              child: Text(
                next == null
                    ? 'Aşamalar'
                    : _paid(next)
                    ? 'Premium ile aç'
                    : blueprints.indexOf(next) ~/ 3 > _index ~/ 3
                    ? 'Sonraki Stage'
                    : 'Sonraki Model',
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hekzagram 3D')),
        body: Center(
          child: _loadFailed
              ? TextButton(
                  onPressed: () {
                    setState(() => _loadFailed = false);
                    _load();
                  },
                  child: const Text('Kayıtları yeniden yükle'),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final accent = GameSettingsScope.of(context).accent.color;
    return PopScope(
      canPop: _pendingCell == null,
      child: PlacementResult(
        busy: _missInProgress,
        showRetry: _retryVisible,
        detail: _retryVisible ? _missDetail : '',
        reset: widget.hard,
        onRetry: _retry,
        child: Scaffold(
          backgroundColor: _deep,
          appBar: AppBar(
            backgroundColor: _deep,
            titleSpacing: 0,
            title: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Hekzagram 3D',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            actions: [
              if (_wonAll)
                IconButton(
                  key: const ValueKey('hex_cup'),
                  tooltip: _showCup ? 'Yapıyı göster' : 'Altın kupam',
                  onPressed: _toggleCup,
                  icon: Icon(
                    _showCup ? Icons.view_in_ar : Icons.emoji_events,
                    color: Colors.amber,
                  ),
                ),
              IconButton(
                key: const ValueKey('random_model'),
                tooltip: 'Rastgele model',
                onPressed: _shuffle,
                icon: const Icon(Icons.casino_outlined, color: _ice),
              ),
              IconButton(
                key: const ValueKey('hex_stages'),
                tooltip: 'Aşamalar ve kayıtlar',
                onPressed: () => _pauseFor(_library),
                icon: const Icon(Icons.layers_outlined),
              ),
              IconButton(
                tooltip: 'Sıfırdan başla',
                onPressed: placed.isEmpty && run.errors == 0
                    ? null
                    : () => _pauseFor(() => _erase(model, restart: true)),
                icon: const Icon(Icons.restart_alt),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, c) {
                final compact = c.maxHeight < 510;
                return Column(
                  children: [
                    _stats(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _showCup ? 'Altın Kupa' : model.title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (_saveFailed)
                            IconButton(
                              tooltip: 'Yeniden kaydet',
                              icon: const Icon(
                                Icons.sync_problem,
                                color: Colors.orange,
                              ),
                              onPressed: () => _track(_save()),
                            )
                          else
                            Icon(
                              _saving ? Icons.sync : Icons.save_outlined,
                              size: 16,
                              color: _ice,
                            ),
                          const SizedBox(width: 6),
                          Text(
                            '${placed.length} / ${model.cells.length}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _ice,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: LinearProgressIndicator(
                        value: placed.length / model.cells.length,
                        color: accent,
                        backgroundColor: const Color(0xff1a3450),
                        minHeight: 3,
                      ),
                    ),
                    Expanded(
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
                            if (_showCup)
                              FutureBuilder<FreeMesh>(
                                future: FreeMesh.load(hexCup),
                                builder: (context, snap) => snap.hasData
                                    ? Glb3DViewer.fromMesh(
                                        mesh: snap.requireData.full,
                                        initialZoom: 1.30,
                                        autoRotate: !GameSettingsScope.of(
                                          context,
                                        ).reducedMotion,
                                      )
                                    : const Center(
                                        child: Icon(
                                          Icons.emoji_events,
                                          color: Colors.amber,
                                          size: 86,
                                        ),
                                      ),
                              )
                            else
                              FreeView(
                                key: _camera,
                                model: model,
                                placed: placed,
                                tool: _selected,
                                onCell: _tap,
                                pendingCell: _pendingCell,
                                explodingCell: _explodingCell,
                              ),
                            if (_celebrate &&
                                !GameSettingsScope.of(context).reducedMotion)
                              const ConfettiOverlay(),
                          ],
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: EsdMatSurfacePainter(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_showCup)
                            TextButton.icon(
                              onPressed: _toggleCup,
                              icon: const Icon(
                                Icons.view_in_ar,
                                color: Colors.white,
                              ),
                              label: Text(
                                model.title,
                                style: const TextStyle(color: Colors.white),
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Row(
                                children: [
                                  for (final side in ViewSide.values)
                                    Expanded(
                                      child: TextButton(
                                        key: ValueKey('side_${side.name}'),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          foregroundColor: _ice,
                                        ),
                                        onPressed: () =>
                                            _camera.currentState?.orient(side),
                                        child: Text(side.label),
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: 'Çapraz bakış',
                                    onPressed: () =>
                                        _camera.currentState?.orient(),
                                    icon: const Icon(
                                      Icons.view_in_ar,
                                      color: _ice,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (complete)
                            _result()
                          else if (!_showCup) ...[
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Geri al',
                                  onPressed: _history.isEmpty ? null : _undo,
                                  icon: const Icon(Icons.undo_rounded),
                                ),
                                Expanded(
                                  child: Text(
                                    _message ??
                                        (_selected == null
                                            ? 'Blok seç · Modeli sürükleyerek çevir'
                                            : '${_selected!.$1.label} · ${_selected!.$2.label}  ·  ${_counts[_selected] ?? 0} kaldı'),
                                    maxLines: 2,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                FutureBuilder<FreeMesh>(
                                  key: ValueKey(model),
                                  future: FreeMesh.load(model),
                                  builder: (context, snapshot) {
                                    if (!snapshot.hasData) {
                                      return const SizedBox(
                                        width: 76,
                                        height: 46,
                                      );
                                    }
                                    final mesh = snapshot.requireData.full;
                                    return HoldModelPreview(
                                      key: const ValueKey(
                                        'trophy_preview_hold',
                                      ),
                                      thumbnail: Semantics(
                                        label: 'Örnek modeli görmek için basılı tut',
                                        image: true,
                                        child: SizedBox(
                                          width: 76,
                                          height: 46,
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: GlbMeshIcon(
                                                  mesh: Future.value(mesh),
                                                  zoom: 1.55,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.touch_app_outlined,
                                                size: 18,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 8),
                                            ],
                                          ),
                                        ),
                                      ),
                                      buildViewer: () => Glb3DViewer.fromMesh(
                                        mesh: mesh,
                                        autoRotate: true,
                                        initialZoom: 1.30,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            SizedBox(
                              height: compact ? 72 : 92,
                              child: ListView.builder(
                                key: const ValueKey('free_tray'),
                                controller: _scroll,
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 5,
                                ),
                                itemExtent: 76,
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
                                        label: '${ore.label} · ${shape.label}',
                                        count: count,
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
