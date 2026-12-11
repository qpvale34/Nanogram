import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../settings/game_settings.dart';
import 'menu_screen.dart';
import 'puzzle_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _collectionKey = 'completed_trophies';
  final Set<String> _solvedIds = {};
  bool _inPlay = false;
  bool _started = false;
  GameSettings _settings = const GameSettings();

  @override
  void initState() {
    super.initState();
    unawaited(_loadCollection());
  }

  Future<void> _loadCollection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList(_collectionKey) ?? [];
      if (mounted && ids.isNotEmpty) setState(() => _solvedIds.addAll(ids));
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<void> _saveCollection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_collectionKey, _solvedIds.toList());
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  void _onPuzzleSolved(String id) {
    if (_solvedIds.contains(id)) return;
    setState(() => _solvedIds.add(id));
    unawaited(_saveCollection());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = GameSettingsScope.of(context);
    _syncAudio();
  }

  void _syncAudio() => unawaited(
    GameAudio.configure(
      effects: _settings.effectsVolume,
      ambience: _settings.musicVolume,
      playing: _inPlay,
    ),
  );

  void _showGame(bool show) {
    setState(() {
      _inPlay = show;
      _started |= show;
    });
    _syncAudio();
  }

  @override
  void dispose() {
    _inPlay = false;
    _syncAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_inPlay,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && _inPlay) _showGame(false);
    },
    child: Scaffold(
      appBar: _inPlay
          ? AppBar(
              title: const Text('Nanogram 3D'),
              actions: [
                Text('${_solvedIds.length}/${kBuiltInPuzzles.length} kupa'),
                IconButton(
                  key: const ValueKey('home_menu_button'),
                  tooltip: 'Ana menü',
                  icon: const Icon(Icons.home_rounded),
                  onPressed: () => _showGame(false),
                ),
              ],
            )
          : null,
      body: IndexedStack(
        index: _inPlay ? 1 : 0,
        children: [
          TickerMode(
            enabled: !_inPlay,
            child: MenuScreen(
              solvedIds: _solvedIds,
              hasStartedPlay: _started,
              onPlay: () => _showGame(true),
            ),
          ),
          if (_started)
            TickerMode(
              enabled: _inPlay,
              child: PuzzleScreen(
                puzzles: kBuiltInPuzzles,
                solvedIds: _solvedIds,
                onPuzzleSolved: _onPuzzleSolved,
              ),
            ),
        ],
      ),
    ),
  );
}
