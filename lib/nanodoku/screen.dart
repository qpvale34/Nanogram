import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/language.dart';
import '../services/sample_ads.dart';
import '../services/game_feedback.dart';
import '../viewer/voxel_canvas_3d.dart';
import 'campaign.dart';
import 'board.dart';
import 'cat.dart';
import 'collection.dart';
import 'records.dart';
import 'quests.dart';
import '../services/game_audio.dart';
import 'motion.dart';
import 'league.dart';
import 'premium.dart';
import 'options.dart';
import 'award.dart';
import 'shortcuts.dart';
import 'sharing.dart';
import 'support.dart';

part 'tutorial.dart';

const _aqua = Color(0xff72f6e1);
const _gold = Color(0xffffc875);
const _night = Color(0xff081828);

// VoxelTable passes 96% of the cell width. Let the portrait use the
// decorative inset without changing the hit target or cropping its atlas.
Widget _blockCat(double side, Widget Function(double) buildCat) {
  final size = side * 1.04;
  return OverflowBox(
    minWidth: size,
    maxWidth: size,
    minHeight: size,
    maxHeight: size,
    child: buildCat(size),
  );
}

const _palette = [
  Color(0xff52d9ce),
  Color(0xffffab87),
  Color(0xffb7a3ff),
  Color(0xffffd669),
  Color(0xff349bf7),
  Color(0xfffa90ba),
  Color(0xffbadd78),
  Color(0xffaebdd3),
];

class NanodokuScreen extends StatefulWidget {
  const NanodokuScreen({
    super.key,
    this.replay,
    this.daily,
    this.showAds = false,
    this.watchAd,
  }) : assert(replay == null || daily == null);
  final int? replay, daily;
  final bool showAds;
  final Future<RewardResult> Function()? watchAd;
  @override
  State<NanodokuScreen> createState() => _NanodokuScreenState();
}

class _NanodokuScreenState extends State<NanodokuScreen>
    with WidgetsBindingObserver {
  final _watch = Stopwatch();
  int _previousMs = 0;
  int get _ms => _previousMs + _watch.elapsedMilliseconds;
  final _ticks = Stream.periodic(
    const Duration(seconds: 1),
    (i) => i,
  ).asBroadcastStream(onCancel: (sub) => sub.cancel());
  final _history = <Set<int>>[];

  void _editMarks(VoidCallback action) {
    final before = {..._marks};
    _change(action);
    if (before.length != _marks.length || !before.containsAll(_marks)) {
      _history.add(before);
      if (!_markClock.isRunning || _markClock.elapsedMilliseconds > 75) {
        _markClock
          ..reset()
          ..start();
        GameAudio.play('nano_mark');
      }
    }
  }

  void _undo() {
    if (_history.isEmpty) return;
    GameAudio.play('nano_tap');
    _change(() {
      _marks
        ..clear()
        ..addAll(
          _history.removeLast().where(
            (i) => !_cats.contains(i) && !_misses.contains(i),
          ),
        );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_ready || _done || _away) return;
    if (state == AppLifecycleState.resumed) {
      _watch.start();
    } else {
      _watch.stop();
      _store();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _watch.stop();
    if (_ready && !_done) _store();
    super.dispose();
  }

  String _time(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}';

  bool _away = false;
  Future<void> _pauseFor(Future<void> Function() visit) async {
    if (_away || !_ready) return;
    _watch.stop();
    if (!_done) _store();
    _away = true;
    await visit();
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    setState(() => _away = false);
    if (!_done &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _watch.start();
    }
  }

  Future<void> _options() => _pauseFor(() async {
    final deleted = await showNanoOptions(context, _save, playing: true);
    if (mounted && deleted) Navigator.pop(context, true);
  });

  Future<void> _shop() => _pauseFor(
    () => Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => PremiumPage(_save)),
    ),
  );

  Widget _score() {
    final points = League(_save).points;
    return TextButton.icon(
      key: const ValueKey('nano_share_score'),
      style: TextButton.styleFrom(
        foregroundColor: _gold,
        backgroundColor: _gold.withValues(alpha: .11),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        minimumSize: const Size(48, 34),
      ),
      onPressed: () => _pauseFor(() => AwardPage.open(context, _save)),
      icon: const Icon(Icons.ios_share_rounded, size: 17),
      label: Text(
        context.tr('$points puan', '$points pts'),
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }

  late SharedPreferences _prefs;
  late String _key;
  late Campaign _save;
  late PremiumAccess _premium;
  late CatJournal _journal;
  int _earned = 0, _gained = 0;
  int get _wonSeconds => math.max(1, (_ms / 1000).ceil());
  bool _personalBest = false;
  final _markClock = Stopwatch();
  int get _companion =>
      _journal.favorite ??
      (widget.daily == null ? companionAt(_level) : _island.index);
  bool _tilted = true, _usedHint = false;
  bool get _single => widget.replay != null || widget.daily != null;
  Island get _island => widget.daily != null
      ? islands[widget.daily! % islands.length]
      : Island.of(_level);
  int get _stars => math.max(1, 3 - _misses.length - (_usedHint ? 1 : 0));
  bool get _cleared => !_single && _won && _level == _island.last;
  late NanodokuBoard _board;
  bool _ready = false, _coords = false, _auto = false;
  int _level = 1;
  bool get _allowAssists => widget.daily == null && _level == 1;
  final _cats = <int>{}, _marks = <int>{}, _misses = <int>{};
  ({int cell, int group})? _hint;
  int? _focus;
  bool get _won => _cats.length == _board.size;
  bool get _done => _won || _misses.length >= 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _save = Campaign(_prefs);
    _premium = PremiumAccess(_save);
    _journal = CatJournal(_save);
    _key = widget.daily == null ? _save.key : _save.dailyKey;
    final data = _prefs.getStringList(_key) ?? [];
    _level = widget.daily ?? widget.replay ?? _save.unlocked;
    _board = NanodokuBoard.forLevel(_level);
    _coords = data.contains('coords');
    _auto = _allowAssists && data.contains('auto');
    _tilted = !data.contains('flat');
    if (widget.replay == null && data.firstOrNull == '$_level') {
      _usedHint = data.contains('hint');
      for (final entry in data.skip(1)) {
        if (entry.length < 2) continue;
        final i = int.tryParse(entry.substring(1));
        if (entry.startsWith('t') && i != null && i >= 0) _previousMs = i;
        if (i == null || i < 0 || i >= _board.regions.length) continue;
        if (entry.startsWith('c') && _board.isCat(i)) _cats.add(i);
        if (entry.startsWith('m')) _marks.add(i);
        if (entry.startsWith('x') && !_board.isCat(i)) _misses.add(i);
      }
    }
    if (_won && !_single) {
      _save.complete(_level, _stars);
      _reset(_level + 1);
      _store();
    }
    if (!_done) _watch.start();
    setState(() => _ready = true);
  }

  void _change(VoidCallback update) {
    setState(() {
      _hint = null;
      _focus = null;
      update();
    });
    _store();
  }

  void _store() {
    if (widget.replay != null || _away) return;
    _prefs.setStringList(_key, [
      '$_level',
      't$_ms',
      if (_usedHint) 'hint',
      if (!_tilted) 'flat',
      if (_coords) 'coords',
      if (_allowAssists && _auto) 'auto',
      for (final i in _cats) 'c$i',
      for (final i in _marks) 'm$i',
      for (final i in _misses) 'x$i',
    ]);
  }

  void _guess(int i) {
    if (_done || _cats.contains(i) || _misses.contains(i)) return;
    _change(() {
      _marks.remove(i);
      if (_board.isCat(i)) {
        _cats.add(i);
        _focus = i;
        if (_won) {
          _watch.stop();
          _earned = _journal.record(
            DateTime.now(),
            flawless: _misses.isEmpty,
            unaided: !_usedHint,
          );
          final seconds = _wonSeconds;
          final records = NanoRecords(_save);
          final prior = widget.daily == null ? records.best(_level) : null;
          _personalBest = prior != null && seconds < prior;
          records.win(level: _level, seconds: seconds, daily: widget.daily);
          _gained = League(_save)
              .record(level: _level, stars: _stars, daily: widget.daily);
        }
        GameFeedback.confirmPlacement(context, cue: 'nano_place_$_companion');
        if (_won) GameAudio.play(_cleared ? 'nano_island' : 'nano_win');
      } else {
        _misses.add(i);
        if (_done) _watch.stop();
        GameFeedback.rejectPlacement(context, cue: 'nano_miss');
      }
    });
    if (_cleared && _level == islands.last.last) {
      AwardPage.open(context, _save, trophy: true, finale: true);
    }
  }

  void _reset(int level) {
    _level = level;
    _board = NanodokuBoard.forLevel(level);
    _cats.clear();
    _marks.clear();
    _history.clear();
    _previousMs = 0;
    _watch
      ..reset()
      ..start();
    _misses.clear();
    _earned = 0;
    _gained = 0;
    _personalBest = false;
    _auto = false;
    _usedHint = false;
    _focus = null;
    _hint = null;
  }

  bool _advancing = false;
  Future<void> _advance() async {
    if (_advancing || !_done || _away) return;
    _advancing = true;
    try {
      GameAudio.play('nano_tap');
      if (_won &&
          !_single &&
          widget.showAds &&
          _level >= 2 &&
          !_premium.active) {
        final shop = await offerSupport(
          context,
          _save,
          completedLevel: _level,
          watchAd: widget.watchAd,
        );
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        if (shop && !_premium.active) {
          await Navigator.push<void>(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PremiumPage(_save, focusBundle: true),
            ),
          );
          if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        }
      }
      if (_won && (_single || _cleared)) {
        await Navigator.maybePop(context);
        return;
      }
      _change(() => _reset(_won ? _level + 1 : _level));
    } finally {
      _advancing = false;
    }
  }

  String _message(BuildContext context) {
    final hint = _hint;
    if (hint != null) {
      return [
        context.tr(
          'Bu renkte tek olası kare kaldı.',
          'Only one possible tile in this color.',
        ),
        context.tr(
          'Bu satırda tek olası kare kaldı.',
          'Only one possible tile in this row.',
        ),
        context.tr(
          'Bu sütunda tek olası kare kaldı.',
          'Only one possible tile in this column.',
        ),
      ][hint.group];
    }
    if (_focus != null) {
      return context.tr(
        'Soluk karelere başka kedi gelemez.',
        'Faded tiles cannot hold another cat.',
      );
    }
    return context.tr(
      'X için dokun veya kaydır. Kedi için çift dokun.',
      'Tap or swipe for X. Double tap for a cat.',
    );
  }

  Widget _tile(BuildContext context, int i, double side, bool numbers) {
    final n = _board.size;
    final r = i ~/ n, c = i % n;
    final cat = _cats.contains(i);
    final miss = _misses.contains(i);
    final hint = _hint?.cell == i;
    final blocked = _auto && _cats.any((j) => _board.excludes(i, j));
    final faded = !cat && _focus != null && _board.excludes(i, _focus!);
    final marked = _marks.contains(i) || blocked || _won;
    final locked = _done || cat || miss;
    final region = _board.regions[i];

    final coordinate = '${String.fromCharCode(65 + c)}${r + 1}';
    final state = cat
        ? context.tr('kedi', 'cat')
        : miss
        ? context.tr('hata', 'miss')
        : hint
        ? context.tr('ipucu', 'hint')
        : marked
        ? context.tr('çarpı', 'cross')
        : '';
    return Semantics(
      label:
          '$coordinate, ${context.tr("bölge", "region")} ${region + 1}, $state',
      hint: locked
          ? null
          : context.tr(
              'İşaretle veya kedi için basılı tut',
              'Mark or hold to place a cat',
            ),
      button: !locked,
      child: GestureDetector(
        key: ValueKey('nano_cell_$i'),
        behavior: HitTestBehavior.opaque,
        onTap: locked
            ? null
            : () {
                if (_done || _cats.contains(i) || _misses.contains(i)) return;
                _editMarks(() {
                  if (!_marks.remove(i) && !blocked) _marks.add(i);
                });
              },
        onDoubleTap: locked ? null : () => _guess(i),
        onLongPress: locked ? null : () => _guess(i),
        child: AnimatedContainer(
          duration: quietMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 165),
          margin: const EdgeInsets.all(1.6),
          decoration: BoxDecoration(
            color: faded || miss
                ? _night.withValues(alpha: .37)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(side * .18),
            border: Border.all(
              color: hint
                  ? Colors.white
                  : cat
                  ? _gold
                  : Colors.transparent,
              width: hint ? 3 : 1,
            ),
            boxShadow: hint || cat
                ? [
                    BoxShadow(
                      color: (hint ? Colors.white : _gold).withValues(
                        alpha: .48,
                      ),
                      blurRadius: 9,
                    ),
                  ]
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (cat)
                _blockCat(
                  side,
                  (size) => Reaction(
                    _won ? Beat.reward : Beat.rescue,
                    key: ValueKey('rescue_${i}_$_won'),
                    seed: i,
                    child: Tabby(
                      key: ValueKey('nano_cat_$i'),
                      size: size,
                      closeUp: true,
                      index: _companion,
                      charm: _journal.charm,
                      wings: _journal.wings,
                      mask: _premium.mask,
                      earrings: _journal.earrings,
                      happy: _won,
                    ),
                  ),
                )
              else if (hint)
                Reaction(
                  Beat.hint,
                  key: const ValueKey('hint'),
                  child: Icon(
                    Icons.question_mark_rounded,
                    size: side * .60,
                    color: _night,
                  ),
                )
              else if (miss)
                Reaction(
                  Beat.miss,
                  key: const ValueKey('miss'),
                  child: Icon(
                    Icons.cancel_rounded,
                    size: side * .58,
                    color: const Color(0xff970b3b),
                  ),
                )
              else if (marked)
                Reaction(
                  Beat.stamp,
                  key: const ValueKey('stamp'),
                  child: Icon(
                    Icons.close_rounded,
                    key: ValueKey('nano_mark_$i'),
                    size: side * .54,
                    color: _night.withValues(
                      alpha: blocked || _won ? .32 : .72,
                    ),
                  ),
                ),
              if (_coords && !cat)
                Positioned(
                  left: 2,
                  top: 0,
                  child: Text(
                    coordinate,
                    style: TextStyle(
                      color: _night,
                      fontSize: math.min(10.0, side * .22),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              if (numbers)
                Positioned(
                  right: cat ? 0 : 2,
                  bottom: cat ? 0 : 2,
                  child: ExcludeSemantics(
                    child: Container(
                      key: ValueKey('nano_region_badge_$i'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: _night.withValues(alpha: .86),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${region + 1}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: (side * .22).clamp(9.0, 12.0),
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(double width) {
    final numbers = showRegionNumbers(_save);
    return VoxelTable(
      key: ValueKey('nano_board_$_level'),
      skin: _premium.skin,
      count: _board.size,
      width: width,
      regions: _board.regions,
      palette: _palette,
      onSwipe: _done
          ? null
          : (cells) {
              final clear = _marks.contains(cells.first);
              _editMarks(() {
                for (final i in cells) {
                  if (_cats.contains(i) || _misses.contains(i)) continue;
                  if (clear) {
                    _marks.remove(i);
                  } else if (!_auto ||
                      !_cats.any((cat) => _board.excludes(i, cat))) {
                    _marks.add(i);
                  }
                }
              });
            },
      tilted: _tilted,
      accent: _premium.themeIndex == 0
          ? catRoster[_companion].tint
          : _premium.accent,
      tile: (index, side) => _tile(context, index, side, numbers),
    );
  }

  Widget _tool(
    IconData icon,
    String label,
    VoidCallback? tap, {
    bool active = false,
  }) {
    final color = tap == null
        ? Colors.white38
        : active
        ? _gold
        : _aqua;
    return Expanded(
      child: TextButton(
        key: icon == Icons.undo_rounded ? const ValueKey('nano_undo') : null,
        style: TextButton.styleFrom(
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        onPressed: tap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rules() {
    final labels = [
      context.tr('Her renkte\n1 kedi', '1 cat per\ncolor'),
      context.tr('Her satır ve\nsütunda 1', '1 per row\nand column'),
      context.tr('Çapraz temas\nyasak', 'No diagonal\ncontact'),
    ];
    return Row(
      children: [
        for (int i = 0; i < 3; i++)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
              decoration: BoxDecoration(
                color: _hint?.group == i
                    ? _gold.withValues(alpha: .2)
                    : Colors.white.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _completedStage() {
    final day = widget.daily;
    if (day != null) {
      final date = DateTime.parse(day.toString())
          .toIso8601String()
          .split('T')
          .first;
      return context.tr('Günlük $date', 'Daily $date');
    }
    final area = _level > islands.last.last
        ? context.tr('Sonsuz', 'Endless')
        : '${context.tr("Ada", "Island")} ${_island.index + 1}';
    return '$area · ${context.tr("Bölüm", "Level")} $_level';
  }

  Widget _actions() {
    if (_done) {
      final next = FilledButton.icon(
        key: ValueKey(_won ? 'nano_next' : 'nano_retry'),
        style: FilledButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _night,
          minimumSize: _won ? const Size(0, 48) : const Size(200, 48),
        ),
        onPressed: _advance,
        icon: Icon(_won ? Icons.arrow_forward_rounded : Icons.replay_rounded),
        label: Text(
          _won
              ? _cleared
                    ? (_level == 48
                          ? context.tr(
                              'Sonsuz mod açıldı',
                              'Endless mode unlocked',
                            )
                          : context.tr(
                              'Ada ${_island.index + 2} açıldı',
                              'Island ${_island.index + 2} unlocked',
                            ))
                    : _single
                    ? context.tr('Adalara dön', 'Back to islands')
                    : context.tr('Sonraki bölüm', 'Next level')
              : context.tr('Tekrar dene', 'Try again'),
        ),
      );
      if (!_won) return next;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: next),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            key: const ValueKey('nano_share_level'),
            tooltip: context.tr('Paylaş', 'Share'),
            style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              final text = formatLevelShareText(
                turkish: !context.isEnglish,
                playerName: _save.label(context),
                stage: _completedStage(),
                seconds: _wonSeconds,
                gained: _gained,
                total: League(_save).points,
              );
              shareLevelResult(context, text);
            },
          ),
        ],
      );
    }
    return Row(
      children: [
        _tool(
          Icons.undo_rounded,
          context.tr('Geri al', 'Undo'),
          _history.isEmpty ? null : _undo,
        ),
        _tool(
          Icons.cleaning_services_outlined,
          context.tr('X’leri sil', 'Clear X'),
          () => _editMarks(_marks.clear),
        ),
        if (_allowAssists) ...[
          _tool(
            Icons.auto_fix_high_rounded,
            context.tr('Oto X', 'Auto X'),
            () => _change(() => _auto = !_auto),
            active: _auto,
          ),
          _tool(
            Icons.lightbulb_outline_rounded,
            context.tr('İpucu', 'Hint'),
            () => setState(() {
              _focus = null;
              _hint = _hint == null ? _board.hint(_cats) : null;
              if (_hint != null) {
                _usedHint = true;
                GameAudio.play('nano_hint');
                _store();
              }
            }),
            active: _hint != null,
          ),
        ],
        _tool(
          Icons.grid_4x4_rounded,
          context.tr('Koordinat', 'Coords'),
          () => _change(() => _coords = !_coords),
          active: _coords,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final backdrop = _ready && _premium.themeIndex != 0
        ? _premium.background
        : _night;
    return Scaffold(
      backgroundColor: backdrop,
      appBar: AppBar(
        titleSpacing: 0,
        leadingWidth: 48,
        title: !_ready
            ? const Text(
                'NANODOKU',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19),
              )
            : NanoShortcuts(
                dark: true,
                collection: () => _pauseFor(
                  () => Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => CatCollection(_journal),
                    ),
                  ),
                ),
                records: () => _pauseFor(() => showNanoRecords(context, _save)),
                premium: _shop,
              ),
        actions: [
          if (_ready)
            IconButton(
              key: const ValueKey('game_settings'),
              onPressed: _options,
              icon: const Icon(Icons.settings_outlined),
              tooltip: context.tr('Ayarlar', 'Settings'),
            ),
          if (_ready)
            IconButton(
              key: const ValueKey('nano_view'),
              tooltip: _tilted
                  ? context.tr('Üstten bak', 'Top view')
                  : context.tr('3D görünüm', '3D view'),
              icon: Icon(
                _tilted ? Icons.grid_view_rounded : Icons.view_in_ar_rounded,
              ),
              onPressed: () => _change(() => _tilted = !_tilted),
            ),
        ],
        centerTitle: true,
        backgroundColor: backdrop,
        foregroundColor: _ready ? _premium.accent : _aqua,
      ),
      // Keep the result buttons reachable even with the banner and large text.
      bottomNavigationBar: _ready && _done
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Center(heightFactor: 1, child: _actions()),
              ),
            )
          : null,
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final compact = _done && box.maxHeight < 590;
                  final width = math.min(
                    700.0,
                    math.min(
                      box.maxWidth - 10,
                      math.max(
                        288.0,
                        (box.maxHeight - (_done ? 208 : 268)) /
                            (_tilted ? 1.06 : 1.12),
                      ),
                    ),
                  );
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Center(
                        child: SizedBox(
                          width: width,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!compact) const SizedBox(height: 6),
                              if (!compact)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    widget.daily != null
                                        ? context.tr(
                                            'Günün bulmacası',
                                            'Daily puzzle',
                                          )
                                        : _level > 48
                                        ? context.tr(
                                            'Sonsuz · Tur ${expedition(_level) + 1} · ${expeditionStep(_level) + 1}/$expeditionLength',
                                            'Endless · Round ${expedition(_level) + 1} · ${expeditionStep(_level) + 1}/$expeditionLength',
                                          )
                                        : '${context.tr("Ada", "Island")} ${_island.index + 1} · ${_island.name(context)}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Semantics(
                                    label: catRoster[_companion].cat,
                                    child: Tabby(
                                      key: const ValueKey('nano_companion'),
                                      size: width >= 360 ? 56 : 52,
                                      closeUp: true,
                                      index: _companion,
                                      charm: _journal.charm,
                                      wings: _journal.wings,
                                      mask: _premium.mask,
                                      earrings: _journal.earrings,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_cats.length}/${_board.size}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        widget.daily != null
                                            ? _island.cat
                                            : context.tr(
                                                '${playerPrefix(_save)}Bölüm $_level',
                                                '${playerPrefix(_save)}Level $_level',
                                              ),
                                        style: const TextStyle(
                                          color: _gold,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                  for (int j = 0; j < 3; j++)
                                    Icon(
                                      j < 3 - _misses.length
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      color: j < 3 - _misses.length
                                          ? const Color(0xffff6985)
                                          : Colors.white38,
                                      size: 21,
                                    ),
                                ],
                              ),
                              if (!compact) ...[
                                const SizedBox(height: 6),
                                _rules(),
                              ],
                              SizedBox(height: compact ? 4 : 10),
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  _grid(width),
                                  if (_focus != null && !quietMotion(context))
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: TweenAnimationBuilder<double>(
                                          key: ValueKey('trail_$_focus'),
                                          tween: Tween(begin: 0, end: 1),
                                          duration: const Duration(
                                            milliseconds: 1050,
                                          ),
                                          builder: (_, t, _) => CustomPaint(
                                            painter: _StarTrail(
                                              t,
                                              _premium.accent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (!compact) const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _score(),
                                  if (!_premium.hideTimer || _done) ...[
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: StreamBuilder<int>(
                                          stream: _ticks,
                                          builder: (context, _) {
                                            final best = widget.daily == null
                                                ? NanoRecords(_save)
                                                      .best(_level)
                                                : null;
                                            final elapsed = _won
                                                ? math.max(
                                                    1,
                                                    (_ms / 1000).ceil(),
                                                  )
                                                : _ms ~/ 1000;
                                            return Row(
                                              mainAxisSize: MainAxisSize.min,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                const Icon(
                                                  Icons.timer_outlined,
                                                  size: 16,
                                                  color: _aqua,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  _time(elapsed),
                                                  style: const TextStyle(
                                                    color: _aqua,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                if (best != null) ...[
                                                  const SizedBox(width: 16),
                                                  const Icon(
                                                    Icons.emoji_events_outlined,
                                                    size: 16,
                                                    color: _gold,
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    _time(best),
                                                    style: const TextStyle(
                                                      color: _gold,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (_won)
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 10,
                                  children: [
                                    Reaction(
                                      Beat.reward,
                                      child: StarRating(
                                        stars: _stars,
                                        size: 22,
                                      ),
                                    ),
                                    if (_gained > 0)
                                      Text(
                                        context.tr(
                                          '+$_gained puan',
                                          '+$_gained pts',
                                        ),
                                        key: const ValueKey('nano_points_gain'),
                                        style: const TextStyle(
                                          color: _gold,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    if (_earned > 0)
                                      Text(
                                        context.tr(
                                          '+$_earned yumak',
                                          '+$_earned yarn',
                                        ),
                                        style: const TextStyle(
                                          color: _aqua,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                  ],
                                ),
                              if (!compact) const SizedBox(height: 6),
                              Text(
                                _won
                                    ? _cleared
                                          ? context.tr(
                                              '${_island.cat} kurtuldu!',
                                              '${_island.cat} rescued!',
                                            )
                                          : _personalBest
                                          ? context.tr(
                                              'Yeni süre rekoru!',
                                              'New personal best!',
                                            )
                                          : context.tr(
                                              'Tüm kedileri buldun!',
                                              'All cats found!',
                                            )
                                    : _done
                                    ? context.tr(
                                        'Canın bitti.',
                                        'Out of hearts.',
                                      )
                                    : _message(context),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _done || _hint != null
                                      ? _gold
                                      : Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              if (!_done) ...[
                                const SizedBox(height: 8),
                                _actions(),
                              ],
                              if (!compact) const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _StarTrail extends CustomPainter {
  const _StarTrail(this.t, this.color);
  final double t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    for (int i = 0; i < 18; i++) {
      final u = (t * 1.4 - i * .019).clamp(0.0, 1.0);
      final opacity = math.sin(math.pi * u).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = (i.isEven ? color : _gold).withValues(alpha: opacity)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      final r = (i.isEven ? 5.0 : 3.0) * opacity;
      final dy = size.height * (1 - u);
      final dx = 6 + 12 * math.sin(u * math.pi) + i % 3 * 4;
      final pos = Offset(i.isEven ? dx : size.width - dx, dy);
      canvas.drawLine(pos - Offset(r, 0), pos + Offset(r, 0), paint);
      canvas.drawLine(
        pos - Offset(0, r * 1.4),
        pos + Offset(0, r * 1.4),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarTrail oldDelegate) =>
      t != oldDelegate.t || color != oldDelegate.color;
}
