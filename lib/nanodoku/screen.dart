import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/language.dart';
import '../services/game_feedback.dart';
import 'board.dart';
import 'cat.dart';

const _aqua = Color(0xff72f6e1);
const _gold = Color(0xffffc875);
const _night = Color(0xff081828);
const _palette = [
  Color(0xff75ddc8),
  Color(0xffffab87),
  Color(0xffb7a3ff),
  Color(0xffffd669),
  Color(0xff78c6ff),
  Color(0xfffa90ba),
  Color(0xffbadd78),
  Color(0xffe8e1cf),
];

class NanodokuScreen extends StatefulWidget {
  const NanodokuScreen({super.key});
  @override
  State<NanodokuScreen> createState() => _NanodokuScreenState();
}

class _NanodokuScreenState extends State<NanodokuScreen> {
  late SharedPreferences _prefs;
  late String _key;
  late NanodokuBoard _board;
  bool _ready = false, _coords = false, _auto = false;
  int _level = 1;
  final _cats = <int>{}, _marks = <int>{}, _misses = <int>{};
  ({int cell, int group})? _hint;
  int? _focus;
  bool get _won => _cats.length == _board.size;
  bool get _done => _won || _misses.length >= 3;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _key = 'nanodoku_v1:${_prefs.getString('last_player') ?? ''}';
    final data = _prefs.getStringList(_key) ?? [];
    if (data.isNotEmpty) _level = math.max(1, int.tryParse(data.first) ?? 1);
    _board = NanodokuBoard.forLevel(_level);
    for (final entry in data.skip(1)) {
      if (entry == 'coords') _coords = true;
      if (entry == 'auto') _auto = true;
      if (entry.length < 2) continue;
      final i = int.tryParse(entry.substring(1));
      if (i == null || i < 0 || i >= _board.regions.length) continue;
      if (entry.startsWith('c') && _board.isCat(i)) _cats.add(i);
      if (entry.startsWith('m')) _marks.add(i);
      if (entry.startsWith('x') && !_board.isCat(i)) _misses.add(i);
    }
    setState(() => _ready = true);
  }

  void _change(VoidCallback update) {
    setState(() {
      _hint = null;
      _focus = null;
      update();
    });
    _prefs.setStringList(_key, [
      '$_level',
      if (_coords) 'coords',
      if (_auto) 'auto',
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
        GameFeedback.confirmPlacement(context);
      } else {
        _misses.add(i);
        GameFeedback.rejectPlacement(context);
      }
    });
  }

  void _advance() {
    _change(() {
      if (_won) _board = NanodokuBoard.forLevel(++_level);
      _cats.clear();
      _marks.clear();
      _misses.clear();
    });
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
      'Dokun → ×     Çift dokun → kedi',
      'Tap → ×     Double tap → cat',
    );
  }

  Widget _tile(BuildContext context, int i, double side) {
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
    final color = _palette[region];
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
                _change(() {
                  if (!_marks.remove(i) && !blocked) _marks.add(i);
                });
              },
        onDoubleTap: locked ? null : () => _guess(i),
        onLongPress: locked ? null : () => _guess(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 165),
          margin: const EdgeInsets.all(1.6),
          decoration: BoxDecoration(
            color: Color.lerp(color, _night, faded || miss ? .40 : 0),
            borderRadius: BorderRadius.circular(side * .18),
            border: Border.all(
              color: hint
                  ? Colors.white
                  : cat
                  ? _gold
                  : Colors.white24,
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
                Tabby(
                  key: ValueKey('nano_cat_$i'),
                  size: side * .84,
                  happy: _won,
                )
              else if (hint)
                Icon(
                  Icons.question_mark_rounded,
                  size: side * .60,
                  color: _night,
                )
              else if (miss)
                Icon(
                  Icons.cancel_rounded,
                  size: side * .58,
                  color: const Color(0xff970b3b),
                )
              else if (marked)
                Icon(
                  Icons.close_rounded,
                  key: ValueKey('nano_mark_$i'),
                  size: side * .54,
                  color: _night.withValues(alpha: blocked || _won ? .32 : .72),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(double width) {
    final n = _board.size;
    final side = width / n;
    return SizedBox.square(
      dimension: width,
      child: Column(
        children: [
          for (var row = 0; row < n; row++)
            Expanded(
              child: Row(
                children: [
                  for (int col = 0; col < n; col++)
                    Expanded(
                      child: SizedBox.expand(
                        child: _tile(context, row * n + col, side),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tool(
    IconData icon,
    String label,
    VoidCallback tap, {
    bool active = false,
  }) {
    final color = active ? _gold : _aqua;
    return Expanded(
      child: TextButton(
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

  Widget _actions() {
    if (_done) {
      return FilledButton.icon(
        key: ValueKey(_won ? 'nano_next' : 'nano_retry'),
        style: FilledButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _night,
          minimumSize: const Size(200, 48),
        ),
        onPressed: _advance,
        icon: Icon(_won ? Icons.arrow_forward_rounded : Icons.replay_rounded),
        label: Text(
          _won
              ? context.tr('Sonraki bölüm', 'Next level')
              : context.tr('Tekrar dene', 'Try again'),
        ),
      );
    }
    return Row(
      children: [
        _tool(
          Icons.cleaning_services_outlined,
          context.tr('X’leri sil', 'Clear X'),
          () => _change(_marks.clear),
        ),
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
          }),
          active: _hint != null,
        ),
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
    return Scaffold(
      backgroundColor: _night,
      appBar: AppBar(
        title: const Text(
          'NANODOKU',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 19,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
        backgroundColor: _night,
        foregroundColor: _aqua,
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = math.min(
                    490.0,
                    math.min(
                      box.maxWidth - 28,
                      math.max(260.0, box.maxHeight - 252),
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
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Tabby(happy: _won),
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
                                        context.tr(
                                          'Bölüm $_level',
                                          'Level $_level',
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
                              const SizedBox(height: 14),
                              _rules(),
                              const SizedBox(height: 18),
                              _grid(width),
                              const SizedBox(height: 16),
                              Text(
                                _won
                                    ? context.tr(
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
                              const SizedBox(height: 8),
                              _actions(),
                              const SizedBox(height: 8),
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
