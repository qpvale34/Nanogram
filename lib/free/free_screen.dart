import 'dart:async';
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
import 'blueprints.dart';
import 'free_mesh.dart';
import 'free_model.dart';
import 'free_store.dart';
import 'free_view.dart';

const _ice = Color(0xff68e7ff);
const _deep = Color(0xff071424);

class FreeScreen extends StatefulWidget {
  const FreeScreen({super.key, required this.player});
  final String player;
  @override
  State<FreeScreen> createState() => _FreeScreenState();
}

class _FreeScreenState extends State<FreeScreen> {
  late final _store = FreeStore(widget.player);
  final _camera = GlobalKey<FreeViewState>();
  final _scroll = ScrollController();
  final _random = math.Random();
  final _history = <Cell>[];
  final _progress = <String, Set<Cell>>{};
  Blueprint? _current;
  Blueprint get model => _current!;
  Set<Cell> get placed => _progress[model.id] ?? const {};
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
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final progress = await _store.load(blueprints);
      await (await SharedPreferences.getInstance()).setString(
        'free_player',
        widget.player,
      );
      final last = await _store.lastModel();
      if (!mounted) return;
      _progress.addAll(progress);
      final saved = blueprints.where((m) => m.id == last).firstOrNull;
      _open(saved ?? blueprints.first);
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
  }

  void _shuffle() {
    GameFeedback.button(context);
    final choices = blueprints.where((b) => b != model).toList();
    final unfinished = choices
        .where((b) => _progress[b.id]?.length != b.cells.length)
        .toList();
    final pool = unfinished.isEmpty ? choices : unfinished;
    _open(pool[_random.nextInt(pool.length)]);
  }

  void _tap(Cell cell) {
    if (complete) return;
    if (_selected == null) {
      setState(() => _message = 'Önce tepsiden bir blok seç.');
      return;
    }
    if (placed.contains(cell)) {
      setState(() => _message = 'Bu yuva dolu. Modeli çevirebilirsin.');
      return;
    }
    if (model.cells[cell]!.tool != _selected) {
      _camera.currentState?.reject(cell);
      GameFeedback.block(context);
      GameAudio.play('fail_explosion');
      setState(() => _message = 'Blok uymadı. Örneğe basılı tut.');
      return;
    }
    GameFeedback.block(context);
    setState(() {
      _history.add(cell);
      _progress[model.id] = {...placed, cell};
      _message = null;
      _updateTools();
      _celebrate = complete;
    });
    GameAudio.play(complete ? 'win_chimes' : 'snap');
    _track(_store.save(model, placed));
  }

  void _undo() {
    if (_history.isEmpty) return;
    final cell = _history.removeLast();
    setState(() {
      _progress[model.id] = {...placed}..remove(cell);

      _celebrate = false;
      _message = null;
      _updateTools();
    });
    _track(_store.save(model, placed));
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
              ? '${widget.player} için tüm Serbest Mod kayıtları silinecek.'
              : '${target.title} ilerlemesi silinecek. Diğer modeller korunacak.',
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
        _progress.clear();
      } else {
        _progress.remove(target.id);
      }
    });
    if (all || target == model) _open(model);
  }

  Future<void> _library() async {
    GameFeedback.button(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _deep,
      builder: (ctx) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .8,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Text(
                '${widget.player} · Modellerim',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final b in blueprints)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SizedBox(
                    width: 58,
                    height: 60,
                    child: GlbMeshIcon(
                      mesh: FreeMesh.load(b).then((m) => m.full),
                      zoom: 1.55,
                    ),
                  ),
                  title: Text(
                    b.title,
                    style: TextStyle(
                      color: b == model ? _ice : Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${_progress[b.id]?.length ?? 0} / ${b.cells.length} blok',
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (b != model) _open(b);
                  },
                  trailing: (_progress[b.id]?.isNotEmpty ?? false)
                      ? IconButton(
                          tooltip: 'Kaydı sil',
                          onPressed: () {
                            Navigator.pop(ctx);
                            _erase(b);
                          },
                          icon: const Icon(Icons.delete_outline),
                        )
                      : const Icon(Icons.chevron_right),
                ),
              const Divider(),
              TextButton.icon(
                onPressed: _progress.values.any((p) => p.isNotEmpty)
                    ? () {
                        Navigator.pop(ctx);
                        _erase(null);
                      }
                    : null,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Tüm Serbest Mod kayıtlarını sil'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Serbest Mod')),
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
    return Scaffold(
      backgroundColor: _deep,
      appBar: AppBar(
        backgroundColor: _deep,
        titleSpacing: 0,
        title: const Text(
          'Serbest Mod',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            key: const ValueKey('random_model'),
            tooltip: 'Rastgele model',
            onPressed: _shuffle,
            icon: const Icon(Icons.casino_outlined, color: _ice),
          ),
          IconButton(
            tooltip: 'Modellerim ve kayıtlar',
            onPressed: _library,
            icon: const Icon(Icons.folder_open_outlined),
          ),
          IconButton(
            tooltip: 'Sıfırdan başla',
            onPressed: placed.isEmpty
                ? null
                : () => _erase(model, restart: true),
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          model.title,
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
                          onPressed: () => _track(_store.save(model, placed)),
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
                        FreeView(
                          key: _camera,
                          model: model,
                          placed: placed,
                          tool: _selected,
                          onCell: _tap,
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
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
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
                              onPressed: () => _camera.currentState?.orient(),
                              icon: const Icon(Icons.view_in_ar, color: _ice),
                            ),
                          ],
                        ),
                      ),
                      if (complete) ...[
                        const Text(
                          'Yapı tamamlandı!',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        FilledButton.icon(
                          onPressed: _shuffle,
                          icon: const Icon(Icons.casino_outlined),
                          label: const Text('Başka model'),
                        ),
                      ] else ...[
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
                                  return const SizedBox(width: 76, height: 46);
                                }
                                final mesh = snapshot.requireData.full;
                                return HoldModelPreview(
                                  key: const ValueKey('trophy_preview_hold'),
                                  thumbnail: Semantics(
                                    label:
                                        'Örnek modeli görmek için basılı tut',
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
                                    initialZoom: 1.55,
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
    );
  }
}
