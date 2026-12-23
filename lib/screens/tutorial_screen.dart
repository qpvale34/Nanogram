import 'package:flutter/material.dart';

import '../free/blueprints.dart';
import '../free/free_mesh.dart';
import '../free/free_model.dart';
import '../free/free_view.dart';
import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';
import '../viewer/voxel_canvas_3d.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/neon_menu_button.dart';
import '../widgets/workbench_board.dart';

const _cyan = Color(0xff73edff);
const _gold = Color(0xffffd374);

/// A disposable practice board. No player, stage, score or save is opened.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, required this.hex, required this.hard});
  final bool hex, hard;
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _house = blueprints.first;
  final _heart = kBuiltInPuzzles.first;
  final _nano = GlobalKey<VoxelCanvas3DState>();
  final _hex = GlobalKey<FreeViewState>();
  late final _mesh = widget.hex
      ? FreeMesh.load(_house).then((m) => m.full)
      : GlbLoader.fromAsset(_heart.glbAssetPath);
  // (x, y, z) in model space. The last window is on the right wall.
  late final List<Cell> _targets = widget.hex
      ? const [(0, 2, 3), (1, 6, 3), (3, 2, 0)]
      : const [(1, 2, 0), (2, 2, 0), (3, 2, 0)];
  late final List<Tool> _tools = widget.hex
      ? [for (final cell in _targets) _house.cells[cell]!.tool]
      : const [
          (OreType.ruby, BlockShape.cube),
          (OreType.gold, BlockShape.cube),
          (OreType.sapphire, BlockShape.cube),
        ];
  int _step = 0;
  int? _selected;
  bool _miss = false;
  double? _startYaw;
  bool get _done => _step == 5;
  bool get _placing => _step >= 2 && !_done;
  int get _count => (_step - 2).clamp(0, 3);
  int get _needed => widget.hex ? _count : 0;
  Cell get _target => _targets[_count];
  double? get _yaw =>
      widget.hex ? _hex.currentState?.cameraYaw : _nano.currentState?.cameraYaw;

  void _center() {
    _nano.currentState?.resetCamera();
    _hex.currentState?.orient(_step == 4 ? ViewSide.right : ViewSide.front);
  }

  void _next() {
    GameFeedback.confirmPlacement(context);
    setState(() {
      _step++;
      _miss = false;
      if (widget.hex) _selected = null;
    });
    if (_step == 2 || (widget.hex && _step == 4)) _center();
    if (_done) {
      _hex.currentState?.orient();
      GameAudio.play('win_chimes');
    }
  }

  void _place(Cell cell) {
    if (!_placing) return;
    if (_selected != _needed || cell != _target) {
      GameFeedback.block(context);
      setState(() => _miss = true);
      return;
    }
    _next();
  }

  void _select(int index) {
    GameFeedback.block(context);
    GameAudio.play('ore_select');
    setState(() {
      _selected = index;
      _miss = index != _needed;
    });
  }

  String get _prompt {
    final tr = context.tr;
    if (_step == 0) {
      return tr(
        'Alttaki küçük resme basılı tut. Örneğe bak, sonra parmağını kaldır.',
        'Hold the little picture below. Look at the model, then lift your finger.',
      );
    }
    if (_step == 1) {
      return widget.hex
          ? tr(
              'Evin yanlarını keşfet! Parmağını evin üzerinde sağa kaydır ve bırak.',
              'Explore the sides! Slide your finger across the house and let go.',
            )
          : tr(
              'Kalbi çevir! Parmağını sağa kaydır ve bırak.',
              'Turn the heart! Swipe sideways over it and let go.',
            );
    }
    if (_done) {
      return widget.hard
          ? tr(
              'Zor oyunda yanlış blok modeli sıfırlar. Emin değilsen önce örneğe bak.',
              'In Hard mode, a mistake resets the model. Check the picture if you’re unsure.',
            )
          : tr(
              'Kolay oyunda hata yaparsan doğru blokların kalır. Tekrar deneyebilirsin!',
              'In Easy mode, a mistake leaves your good blocks in place. Try again!',
            );
    }
    if (_selected != _needed) {
      if (_miss) {
        return tr(
          'Bir daha dene. Altın çerçevedeki parçaya dokun.',
          'Try again. Tap the piece with the gold border.',
        );
      }
      if (!widget.hex) {
        return tr(
          'Kalp kırmızı. Aşağıdan kırmızı yakutu seç.',
          'The heart is red. Pick the red ruby below.',
        );
      }
      return [
        tr('Kapı için altın halkayı seç.', 'Pick the gold ring for the door.'),
        tr(
          'Çatıda bir parça eksik. Kırmızı üçgeni seç.',
          'The roof needs one piece. Pick the red triangle.',
        ),
        tr(
          'Şimdi yan duvardayız. Pencere için turkuaz halkayı seç.',
          'Now look at the side wall. Pick the turquoise ring for the window.',
        ),
      ][_count];
    }
    if (_miss) {
      return tr(
        'Sarı çemberin ortasına dokun. Hata yapabilirsin!',
        'Tap inside the yellow circle. Mistakes are OK!',
      );
    }
    if (!widget.hex && _step == 3) {
      return tr(
        'Şimdi sarı çemberden sağa kaydır. İstersen tek tek de dokun.',
        'Swipe right from the yellow circle. You can also tap one at a time.',
      );
    }
    return tr(
      'Sarı çemberin içindeki boş yere dokun.',
      'Tap the empty spot inside the yellow circle.',
    );
  }

  Widget _board() {
    final missing = _targets.skip(_count).toSet();
    if (widget.hex) {
      return FreeView(
        key: _hex,
        model: _house,
        placed: _house.cells.keys.toSet()..removeAll(missing),
        tool: _selected == null ? null : _tools[_selected!],
        onCell: _place,
      );
    }
    return VoxelCanvas3D(
      key: _nano,
      puzzle: _heart,
      placed: [
        for (int y = 0; y < _heart.height; y++)
          [
            for (int x = 0; x < _heart.size; x++)
              missing.contains((x, y, 0)) ? null : _heart.layers[y][0][x],
          ],
      ],
      pendingCell: null,
      pendingOre: null,
      placementProgress: 0,
      completed: _done,
      explosion: null,
      onPlatformCellTap: (row, col) => _place((col, row, 0)),
      onStroke: _step >= 3 && !_done && _selected == 0
          ? (cells) {
              for (final (row, col) in cells) {
                if (_placing && (col, row, 0) == _target) _place(_target);
              }
            }
          : null,
    );
  }

  Widget _marker() {
    // The view already exists by the time we reach the first placement.
    final camera = widget.hex
        ? _hex.currentState!.cameraChanges
        : _nano.currentState!.cameraChanges;
    return Positioned.fill(
      child: IgnorePointer(
        child: ListenableBuilder(
          listenable: camera,
          builder: (context, _) {
            final p = widget.hex
                ? _hex.currentState!.cellCenter(_target)
                : _nano.currentState!.getPlatformCellScreenCenter(
                    _target.$2,
                    _target.$1,
                  )!;
            return Stack(
              children: [
                Positioned(
                  left: p.dx - 19,
                  top: p.dy - 19,
                  child: Container(
                    key: const ValueKey('lesson_target'),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _gold, width: 3),
                      color: const Color(0x33ffd374),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66ffb428), blurRadius: 12),
                      ],
                    ),
                    child: const Icon(Icons.add, size: 17, color: Colors.white),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _preview() => HoldModelPreview(
    key: const ValueKey('tutorial_preview'),
    onInspected: () {
      if (_step == 0) _next();
    },
    buildViewer: () => FutureBuilder<GlbMeshData>(
      future: _mesh,
      builder: (context, snapshot) => snapshot.hasData
          ? Glb3DViewer.fromMesh(
              mesh: snapshot.requireData,
              frontPreview: true,
              autoRotate:
                  GameSettingsScope.of(context).autoRotatePreview &&
                  !GameSettingsScope.of(context).reducedMotion,
              initialZoom: 1.42,
            )
          : const Center(child: CircularProgressIndicator()),
    ),
    thumbnail: Container(
      height: 78,
      width: 88,
      decoration: BoxDecoration(
        color: const Color(0xff102840),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _step == 0 ? _gold : _cyan, width: 2),
      ),
      child: GlbMeshIcon(mesh: _mesh, zoom: 1.54),
    ),
  );

  Widget _piece(int i) {
    final selected = _selected == i;
    final hint = i == _needed && _selected != _needed;
    final tool = _tools[i];
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Semantics(
          label:
              '${context.localized(tool.$1.label)} ${context.localized(tool.$2.label)}',
          button: true,
          selected: selected,
          child: InkWell(
            key: ValueKey('lesson_tool_$i'),
            onTap: () => _select(i),
            child: Container(
              height: 78,
              decoration: BoxDecoration(
                color: const Color(0xff102840),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: hint
                      ? _gold
                      : selected
                      ? _cyan
                      : Colors.white24,
                  width: hint || selected ? 3 : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (widget.hex)
                    GlbMeshIcon(mesh: FreeMesh.icon(tool), zoom: 1.45)
                  else
                    TrophyOreIcon(ore: tool.$1, puzzleId: _heart.id),
                  if (selected || hint)
                    Positioned(
                      top: 2,
                      right: 2,
                      child: Icon(
                        hint
                            ? Icons.touch_app
                            : i == _needed
                            ? Icons.check_circle
                            : Icons.refresh,
                        size: 18,
                        color: hint ? _gold : _cyan,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final settings = GameSettingsScope.of(context);
    final titles = [
      tr('Örneğe bak', 'See the model'),
      tr('Çevir', 'Turn it'),
      tr('İlk parçan', 'Your first piece'),
      widget.hex
          ? tr('Çatıyı tamamla', 'Fix the roof')
          : tr('Kaydır ve doldur', 'Swipe to fill'),
      widget.hex
          ? tr('Yan pencere', 'Side window')
          : tr('Son yakut', 'Last ruby'),
      tr('Başardın!', 'You did it!'),
    ];
    return Scaffold(
      backgroundColor: const Color(0xff061322),
      appBar: AppBar(
        title: Text(widget.hex ? 'Hekzagram 3D' : 'Nanogram 3D'),
        actions: [
          IconButton(
            tooltip: tr('Baştan dene', 'Try again'),
            icon: const Icon(Icons.replay_rounded),
            onPressed: () {
              setState(() {
                _selected = null;
                _step = 0;
                _miss = false;
              });
              _nano.currentState?.resetCamera();
              _hex.currentState?.orient();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                    child: Row(
                      children: [
                        for (var i = 0; i < 5; i++)
                          Expanded(
                            child: Container(
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: i < _step
                                    ? _cyan
                                    : i == _step
                                    ? _gold
                                    : Colors.white12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    titles[_step],
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 6,
                    ),
                    constraints: const BoxConstraints(
                      minHeight: 76,
                      maxWidth: 440,
                    ),
                    alignment: Alignment.center,
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _prompt,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.25,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: (c.maxHeight - 252).clamp(170.0, 560.0),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Listener(
                          onPointerDown: (_) => _startYaw = _yaw,
                          onPointerUp: (_) {
                            if (_step == 1 &&
                                _startYaw != null &&
                                ((_yaw ?? _startYaw!) - _startYaw!).abs() >
                                    .12) {
                              _next();
                            }
                          },
                          child: _board(),
                        ),
                        if (_placing) _marker(),
                        if (_placing)
                          Positioned(
                            right: 4,
                            top: 4,
                            child: IconButton(
                              tooltip: tr('Hedefi göster', 'Find the target'),
                              icon: const Icon(
                                Icons.center_focus_strong,
                                color: _cyan,
                              ),
                              onPressed: _center,
                            ),
                          ),
                        if (_done &&
                            !settings.reducedMotion &&
                            !MediaQuery.disableAnimationsOf(context))
                          const ConfettiOverlay(),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                    child: _done
                        ? NeonMenuButton(
                            key: const ValueKey('lesson_done'),
                            label: tr('OYUNA DÖN', 'BACK TO GAME'),
                            icon: Icons.play_arrow_rounded,
                            highlighted: true,
                            neonColor: _cyan,
                            onTap: () => Navigator.of(context).pop(),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _preview(),
                              if (_placing) ...[
                                const SizedBox(width: 6),
                                for (var i = 0; i < 3; i++) _piece(i),
                              ] else ...[
                                const SizedBox(width: 18),
                                Icon(
                                  _step == 0
                                      ? Icons.touch_app_rounded
                                      : Icons.swipe_rounded,
                                  size: 36,
                                  color: _gold,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _step == 0
                                        ? tr('Basılı tut', 'Hold')
                                        : tr('Sağa kaydır', 'Swipe right'),
                                    style: const TextStyle(
                                      color: _gold,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  Text(
                    _placing
                        ? tr(
                            'İki parmakla yaklaş. Hedefi kaybedersen ⛶ simgesine dokun.',
                            'Pinch to zoom. Tap ⛶ to find the target.',
                          )
                        : tr(
                            'Alıştırma • Süre ve puan yok',
                            'Practice • No timer or score',
                          ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
