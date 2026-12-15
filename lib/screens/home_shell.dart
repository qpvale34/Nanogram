import '../l10n/language.dart';
import '../free/free_screen.dart';
import 'player_screen.dart';
import 'premium_access.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../services/game_data_reset.dart';
import '../services/premium_pass.dart';
import '../services/sample_ads.dart';
import '../settings/game_settings.dart';
import '../widgets/game_app_bar.dart';
import 'menu_screen.dart';
import 'puzzle_screen.dart';
import '../widgets/reward_offer.dart';
import '../services/stage_rewards.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.pass, this.watchAd});
  final PremiumPass pass;
  final Future<RewardResult> Function()? watchAd;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  String _name = '';
  bool _fresh = false;
  String get _collectionKey => 'completed_trophies:$_name';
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
    widget.pass.addListener(_refreshAccess);
    _maybeRenew();
    GameDataReset.changes.addListener(_onReset);
    unawaited(_loadCollection());
  }

  bool _offering = false;
  Set<int> _nanoStages = {};

  void _refreshAccess() {
    setState(() {});
    _maybeRenew();
  }

  void _maybeRenew() {
    if (_offering || _appPaused || !widget.pass.renewalDue) return;
    _offering = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted || _appPaused || !widget.pass.renewalDue) return;
        final renewed = await showRewardOffer(
          context,
          watchAd: widget.watchAd,
          grant: widget.pass.grantReward,
        );
        if (mounted && !renewed) await widget.pass.declineRenewal();
      } finally {
        _offering = false;
      }
    });
  }

  Future<bool> _unlockStage(
    int stage, {
    required bool hex,
    required String player,
  }) async {
    if (_offering ||
        widget.pass.renewalDue ||
        !StageRewards.stages.contains(stage)) {
      return false;
    }
    _offering = true;
    try {
      return await showRewardOffer(
        context,
        stage: stage,
        game: hex ? 'Hekzagram 3D' : 'Nanogram 3D',
        watchAd: widget.watchAd,
        grant: () => StageRewards(player, hex: hex).unlock(stage),
      );
    } finally {
      _offering = false;
    }
  }

  void _onReset() => setState(() {
    if (GameDataReset.changes.value > 0) {
      _freeName = null;
      _hexHard = false;
      _hexStage = 1;
    } else {
      _name = '';
      _started = _inPlay = _showCup = _nanogramHard = _fresh = false;
      _stage = 1;
      _checkpoint = null;
      _slots = {};
      _nanoStages = {};
      _solvedIds.clear();
      _runNumber++;
    }
  });

  Future<void> _loadCollection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || _started) return;
      _name = prefs.getString('last_player') ?? '';
      _freeName = prefs.getString('free_player');
      _hexHard = prefs.getBool('difficulty.hex.hard') ?? false;
      _nanogramHard = prefs.getBool('difficulty.nano.hard') ?? false;
      final ids = prefs.getStringList(_collectionKey) ?? [];
      setState(() => _solvedIds.addAll(ids));
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<void> _saveCollection() async {
    final key = _collectionKey;
    final ids = _solvedIds.toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, ids);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  bool get _wonAll => kBuiltInPuzzles.every((p) => _solvedIds.contains(p.id));

  void _onPuzzleSolved(String id) {
    if (_solvedIds.contains(id)) return;
    setState(() {
      _solvedIds.add(id);
      _showCup = _wonAll;
    });
    unawaited(_saveCollection());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = GameSettingsScope.of(context);
    _syncAudio();
  }

  bool _inFree = false;
  bool _hexHard = false, _nanogramHard = false;

  Future<void> _setDifficulty(bool hex, bool hard) async {
    setState(() {
      if (hex) {
        _hexHard = hard;
      } else {
        _nanogramHard = hard;
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
        hex ? 'difficulty.hex.hard' : 'difficulty.nano.hard',
        hard,
      );
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  int _hexStage = 1;
  bool _showCup = false;
  void _hexStageChanged(int stage) {
    if (!mounted || !_inFree) return;
    _hexStage = stage;

    _syncAudio();
  }

  String? _freeName;
  bool get _premium => widget.pass.active;
  String? _checkpoint;
  Map<String, String> _slots = {};

  Future<void> _saveSlot(String player, String id, String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'nanogram_slot:$player:$id';
      if (value == null) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, value);
      }
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  Future<bool> _requestPremium() async {
    return PremiumAccess.request(
      context,
      pass: widget.pass,
      watchAd: widget.watchAd,
    );
  }

  Future<void> _saveCheckpoint(String player, String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'nanogram_run:$player';
      if (value == null) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, value);
      }
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  Future<void> _playFree({bool resume = false}) async {
    final player = (resume && _freeName != null)
        ? _freeName
        : await askPlayerName(context, previous: _freeName ?? _name);
    if (!mounted || player == null) return;
    setState(() => _freeName = player);

    _hexStage = 1;

    _inFree = true;
    _syncAudio();
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ListenableBuilder(
            listenable: widget.pass,
            builder: (_, _) => FreeScreen(
              suspended: widget.pass.renewalDue,
              player: player,
              onStageChanged: _hexStageChanged,
              fresh: !resume,
              hard: _hexHard,
              premium: _premium,
              onUnlockStage: (stage) =>
                  _unlockStage(stage, hex: true, player: player),
            ),
          ),
        ),
      );
    } finally {
      _inFree = false;
      if (mounted) _syncAudio();
    }
  }

  int _stage = 1;

  void _onStageChanged(int stage) {
    _stage = stage;

    _syncAudio();
  }

  void _syncAudio() => unawaited(
    GameAudio.configure(
      effects: _settings.effectsVolume,
      ambience: _inPlay || _inFree
          ? _settings.musicVolume
          : _settings.menuMusicVolume,
      playing: !_appPaused,
      track: _inFree
          ? (_hexStage == 5 ? 'game' : 'game${_hexStage + 1}')
          : _inPlay
          ? (_stage == 1 ? 'game' : 'game$_stage')
          : 'menu',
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
      if (!paused) _maybeRenew();
      _syncAudio();
    }
  }

  void _showGame(bool show) {
    setState(() {
      _inPlay = show;
      if (!show) _showCup = false;
      _started |= show;
    });
    _syncAudio();
  }

  Future<void> _enter(bool fresh) async {
    if (_started && !fresh) {
      _showGame(true);
      return;
    }
    final name = !fresh && _name.isNotEmpty
        ? _name
        : await askPlayerName(context, previous: _name);
    if (name == null || !mounted) return;
    final ids = <String>{};
    final slots = <String, String>{};
    final stages = <int>{};
    _checkpoint = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      stages.addAll(await StageRewards(name, hex: false).load());
      final key = 'completed_trophies:$name';
      ids.addAll(prefs.getStringList(key) ?? []);
      if (!prefs.containsKey('last_player')) {
        ids.addAll(prefs.getStringList('completed_trophies') ?? []);
        await prefs.setStringList(key, ids.toList());
        for (final puzzle in kBuiltInPuzzles) {
          final old = prefs.getInt('best_score_${puzzle.id}') ?? 0;
          if (old > 0) await prefs.setInt('record:$name:${puzzle.id}', old);
        }
      }
      await prefs.setString('last_player', name);
      if (fresh) {
        await prefs.remove('nanogram_run:$name');
        await prefs.remove('nanogram_slot:$name:${kBuiltInPuzzles.first.id}');
      }
      for (final p in kBuiltInPuzzles) {
        final data = prefs.getString('nanogram_slot:$name:${p.id}');
        if (data != null) slots[p.id] = data;
      }
      _checkpoint = fresh ? null : prefs.getString('nanogram_run:$name');
    } on MissingPluginException {
      ids.addAll(_name == name ? _solvedIds : <String>{});
    } on PlatformException {
      if (name == _name) ids.addAll(_solvedIds);
    }
    if (!mounted) return;
    setState(() {
      _name = name;
      _fresh = fresh;
      _slots = slots;
      _nanoStages = stages;
      _showCup = false;
      _runNumber++;
      _solvedIds
        ..clear()
        ..addAll(ids);
      _inPlay = _started = true;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.pass.removeListener(_refreshAccess);
    GameDataReset.changes.removeListener(_onReset);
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
          ? GameAppBar(
              title: 'Nanogram 3D',
              player: _name,
              solved: _solvedIds.length,
              total: kBuiltInPuzzles.length,
              onHome: () => _showGame(false),
              trophyAction: _wonAll
                  ? IconButton(
                      key: const ValueKey('nano_cup'),
                      tooltip: _showCup
                          ? context.tr('Yapıyı göster', 'Show model')
                          : context.tr('Altın kupam', 'My gold cup'),
                      icon: Icon(
                        _showCup ? Icons.view_in_ar : Icons.emoji_events,
                        color: Colors.amber,
                      ),
                      onPressed: () => setState(() => _showCup = !_showCup),
                    )
                  : null,
            )
          : null,
      body: IndexedStack(
        index: _inPlay ? 1 : 0,
        children: [
          TickerMode(
            enabled: !_inPlay,
            child: MenuScreen(
              canContinueNano: _started || _name.isNotEmpty,
              canContinueHex: _freeName?.isNotEmpty ?? false,
              nanogramHard: _nanogramHard,
              hexHard: _hexHard,
              onDifficultyChanged: _setDifficulty,
              solvedIds: _solvedIds,
              onContinue: () => _enter(false),
              premium: _premium,
              onPremium: _requestPremium,
              onFreeContinue: () => _playFree(resume: true),
              onNewGame: () => _enter(true),
              onFreeMode: _playFree,
            ),
          ),
          if (_started)
            TickerMode(
              enabled: _inPlay,
              child: PuzzleScreen(
                key: ValueKey(_runNumber),
                hard: _nanogramHard,
                active: _inPlay && !_appPaused && !widget.pass.renewalDue,
                onStageChanged: _onStageChanged,
                playerName: _name,
                showCup: _showCup,
                onHideCup: () {
                  if (_showCup) setState(() => _showCup = false);
                },
                checkpoint: _checkpoint,
                savedRuns: _slots,
                onRunChanged: (id, data) => _saveSlot(_name, id, data),
                onCheckpoint: (data) => _saveCheckpoint(_name, data),
                premium: _premium,
                onUnlockStage: (stage) =>
                    _unlockStage(stage, hex: false, player: _name),
                rewardStages: _nanoStages,
                initialPuzzleIndex: _fresh ? 0 : null,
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
