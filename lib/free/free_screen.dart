import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../widgets/confetti_overlay.dart';
import 'blueprints.dart';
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
  bool _preview = false,
      _celebrate = false,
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
    if (!_counts.containsKey(_selected)) {
      _selected = _tools.where(_counts.containsKey).firstOrNull;
      _reveal();
    }
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _selected == null) return;
      final target = _tools.indexOf(_selected!) * 86.0;
      if (target < _scroll.offset ||
          target + 86 > _scroll.offset + _scroll.position.viewportDimension) {
        _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
      }
    });
  }

  void _open(Blueprint next) {
    setState(() {
      _current = next;
      _preview = _celebrate = false;
      _message = null;
      _history.clear();
      _tools = next.cells.values.map((p) => p.tool).toSet().toList();
      _selected = null;
      _updateTools();
    });
    _camera.currentState?.orient();
    _track(_store.select(next));
  }

  // For each axis look only at the foremost cell in every column.
  void _locate() {
    final tool = _selected;
    if (tool == null) return;
    var best = ViewSide.front;
    var most = 0;
    for (final side in ViewSide.values) {
      final front = <(int, int), (int, Cell)>{};
      for (final cell in model.cells.keys) {
        final (x, y, z) = cell;
        final (u, v, depth) = switch (side) {
          ViewSide.front => (x, y, z),
          ViewSide.back => (x, y, -z),
          ViewSide.left => (y, z, -x),
          ViewSide.right => (y, z, x),
          ViewSide.top => (x, z, y),
          ViewSide.bottom => (x, z, -y),
        };
        final current = front[(u, v)];
        if (current == null || depth > current.$1) {
          front[(u, v)] = (depth, cell);
        }
      }
      final count = front.values
          .where(
            (item) =>
                !placed.contains(item.$2) && model.cells[item.$2]!.tool == tool,
          )
          .length;
      if (count > most) {
        best = side;
        most = count;
      }
    }
    _camera.currentState?.orient(best);
    setState(() {
      _preview = false;
      _message = '${best.label} · $most uygun yuva';
    });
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
    if (complete || _preview) return;
    final need = model.cells[cell]!.tool;
    if (placed.contains(cell)) {
      setState(() => _message = 'Bu parça yerinde. Modeli çevirebilirsin.');
      return;
    }
    if (_selected != need) {
      setState(() {
        _selected = need;
        _message = '${need.$1.label} · ${need.$2.label} seçildi. Tekrar dokun.';
      });
      _reveal();
      GameAudio.play('ore_select');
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
      _selected = model.cells[cell]!.tool;
      _preview = _celebrate = false;
      _message = null;
      _updateTools();
      _reveal();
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
                    child: IgnorePointer(
                      child: FreeView(
                        model: b,
                        placed: const {},
                        tool: null,
                        onCell: (_) {},
                        preview: true,
                      ),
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
                          preview: _preview,
                        ),
                        if (_celebrate &&
                            !GameSettingsScope.of(context).reducedMotion)
                          const ConfettiOverlay(),
                      ],
                    ),
                  ),
                ),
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
                            onPressed: () => _camera.currentState?.orient(side),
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
                Container(
                  decoration: const BoxDecoration(
                    color: Color(0xff0e2339),
                    border: Border(top: BorderSide(color: Color(0xff255372))),
                  ),
                  child: Column(
                    children: [
                      if (complete) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Yapı tamamlandı!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _ice,
                          ),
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
                            IconButton(
                              tooltip: 'Seçili parçanın yerini bul',
                              onPressed: _locate,
                              icon: const Icon(
                                Icons.my_location_rounded,
                                color: _ice,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _preview
                                    ? 'Örnek model'
                                    : _message ??
                                          'Yuvalara dokun · Sürükle ve çevir',
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xffcae7fa),
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _preview = !_preview),
                              icon: Icon(
                                _preview
                                    ? Icons.build
                                    : Icons.visibility_outlined,
                                size: 18,
                              ),
                              label: Text(_preview ? 'İnşa' : 'Örnek'),
                            ),
                          ],
                        ),
                        SizedBox(
                          height: compact ? 72 : 93,
                          child: ListView.builder(
                            controller: _scroll,
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            itemExtent: 86,
                            itemCount: _tools.length,
                            itemBuilder: (context, i) {
                              final t = _tools[i];
                              final count = _counts[t] ?? 0;
                              final selected = t == _selected;
                              return Semantics(
                                button: true,
                                selected: selected,
                                label:
                                    '${t.$1.label} ${t.$2.label}, $count adet',
                                child: GestureDetector(
                                  onTap: count == 0
                                      ? null
                                      : () {
                                          GameFeedback.block(context);
                                          GameAudio.play('ore_select');
                                          setState(() {
                                            _selected = t;
                                            _message = null;
                                            _preview = false;
                                          });
                                        },
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? const Color(0xff194359)
                                          : _deep,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: selected
                                            ? _ice
                                            : const Color(0xff285071),
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    child: Stack(
                                      children: [
                                        Column(
                                          children: [
                                            Expanded(
                                              child: Center(
                                                child: AspectRatio(
                                                  aspectRatio: 1,
                                                  child: PieceIcon(t),
                                                ),
                                              ),
                                            ),
                                            Text(
                                              t.$1.shortLabel,
                                              maxLines: 1,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              t.$2.label,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: _ice,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                          ],
                                        ),
                                        Positioned(
                                          right: 4,
                                          top: 2,
                                          child: Text(
                                            count == 0 ? '✓' : '$count',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                              shadows: [Shadow(blurRadius: 3)],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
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
