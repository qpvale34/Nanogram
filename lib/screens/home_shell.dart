import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import 'menu_screen.dart';
import 'puzzle_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  static const _collectionKey = 'completed_trophies';
  final Set<String> _solvedIds = {};
  bool _inPlay = false;
  bool _started = false;
  int _runNumber = 0;
  bool _appPaused = false;
  GameSettings _settings = const GameSettings();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

  int _stage = 1;
  double _speed = 1;
  void _onTempo(int stage, double speed) {
    _stage = stage;
    _speed = speed;
    _syncAudio();
  }

  void _syncAudio() => unawaited(
    GameAudio.configure(
      effects: _settings.effectsVolume,
      ambience: _inPlay ? _settings.musicVolume : _settings.menuMusicVolume,
      playing: !_appPaused,
      track: _inPlay ? (_stage == 1 ? 'game' : 'game$_stage') : 'menu',
      speed: _inPlay ? _speed : 1,
    ),
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final paused =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden;
    if (_appPaused != paused) {
      setState(() => _appPaused = paused);
      _syncAudio();
    }
  }

  void _showGame(bool show) {
    setState(() {
      _inPlay = show;
      _started |= show;
    });
    _syncAudio();
  }

  void _startNewGame() {
    setState(() {
      _runNumber++;
      _inPlay = true;
      _started = true;
    });
    _syncAudio();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inPlay = false;
    unawaited(GameAudio.configure(effects: 0, ambience: 0, playing: false));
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
                  onPressed: () {
                    GameFeedback.button(context);
                    _showGame(false);
                  },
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
              onContinue: () => _showGame(true),
              onNewGame: _startNewGame,
            ),
          ),
          if (_started)
            TickerMode(
              enabled: _inPlay,
              child: PuzzleScreen(
                key: ValueKey(_runNumber),
                active: _inPlay && !_appPaused,
                onTempo: _onTempo,
                initialPuzzleIndex: _runNumber > 0 ? 0 : null,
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
