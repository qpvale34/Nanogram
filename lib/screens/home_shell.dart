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
import 'saved_players_screen.dart';
import '../models/puzzle_checkpoint.dart';
import '../free/blueprints.dart';
import '../free/free_store.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.pass, this.watchAd});
  final PremiumPass pass;
  final Future<RewardResult> Function()? watchAd;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  String _name = '';
  bool _classic = false, _classicHard = false;
  bool _hasClassic = false, _hasDihe = false;
  String get _prefix => _classic ? 'classic_' : '';
  String get _game => _classic ? 'Nanogram 3D' : 'Dihegram 3D';
  List<NonogramPuzzle> get _models =>
      _classic ? classicPuzzles : kBuiltInPuzzles;
  bool _fresh = false;
  String get _collectionKey => '${_prefix}completed_trophies:$_name';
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
  bool _hasCup = false;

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

  Future<bool> _unlockStage(int stage, {required bool hex}) async {
    if (_offering ||
        widget.pass.renewalDue ||
        stage < 2 ||
        stage > (hex ? blueprints.length : kBuiltInPuzzles.length) ~/ 3) {
      return false;
    }
    _offering = true;
    try {
      final earned = await showRewardOffer(
        context,
        stage: stage,
        game: hex ? 'Hekzagram 3D' : _game,
        watchAd: widget.watchAd,
        grant: widget.pass.grantReward,
      );
      if (earned && mounted) await WidgetsBinding.instance.endOfFrame;
      return mounted && earned && _premium;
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
      if (GameDataReset.lastClassic) {
        _hasClassic = _classicHard = false;
      } else {
        _hasDihe = _nanogramHard = false;
      }
      if (_classic != GameDataReset.lastClassic) return;
      _name = '';
      _started = _inPlay = _showCup = _fresh = false;
      _stage = 1;
      _checkpoint = null;
      _slots = {};
      _hasCup = false;
      _solvedIds.clear();
      _runNumber++;
    }
  });

  Future<void> _loadCollection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || _started) return;
      _name = _players(prefs, false).firstOrNull ?? '';
      _hasDihe = _name.isNotEmpty;
      _hasClassic = _players(prefs, false, classic: true).isNotEmpty;
      _classicHard = prefs.getBool('classic_difficulty.nano.hard') ?? false;
      _freeName = _players(prefs, true).firstOrNull;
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

  Future<void> _saveCollection({bool finished = false}) async {
    final player = _name;
    final key = _collectionKey;
    final ids = _solvedIds.toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (finished) {
        await _finishNano(prefs, player);
      } else {
        await prefs.setStringList(key, ids);
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<void> _finishNano(SharedPreferences prefs, String player) async {
    final prefix = _prefix;
    await prefs.setBool('${prefix}nano_cup:$player', true);
    await prefs.remove('${prefix}nanogram_run:$player');
    for (final p in _models) {
      await prefs.remove('${prefix}nanogram_slot:$player:${p.id}');
    }
    await prefs.setStringList('${prefix}completed_trophies:$player', []);
  }

  bool get _wonAll => _models.every((p) => _solvedIds.contains(p.id));

  void _onPuzzleSolved(String id) {
    if (_solvedIds.contains(id)) return;
    setState(() => _solvedIds.add(id));
    unawaited(_saveCollection());
  }

  void _liftCup() {
    if (!_wonAll) return;
    setState(() {
      _showCup = true;
      _hasCup = true;
      _solvedIds.clear();
      _slots = {};
      _checkpoint = null;
    });
    unawaited(_saveCollection(finished: true));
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
    final key = '${_prefix}nanogram_slot:$player:$id';
    try {
      final prefs = await SharedPreferences.getInstance();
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
    final key = '${_prefix}nanogram_run:$player';
    try {
      final prefs = await SharedPreferences.getInstance();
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

  String _playerIndex(bool hex, bool classic) => hex
      ? 'saved_players:hex'
      : classic
      ? 'classic_saved_players:nano'
      : 'saved_players:nano';

  Future<void> _remember(
    SharedPreferences prefs,
    bool hex,
    String player,
  ) async {
    // Older installations sometimes only stored a last-player pointer.
    final players = {
      player,
      ..._players(prefs, hex, classic: !hex && _classic),
    };
    await prefs.setStringList(
      _playerIndex(hex, !hex && _classic),
      players.toList(),
    );
  }

  List<String> _players(
    SharedPreferences prefs,
    bool hex, {
    bool classic = false,
  }) {
    final names = <String>{};
    final last = prefs.getString(
      hex
          ? 'free_player'
          : classic
          ? 'classic_last_player'
          : 'last_player',
    );
    if (last != null && last.isNotEmpty) names.add(last);
    names.addAll(prefs.getStringList(_playerIndex(hex, classic)) ?? const []);
    final pattern = hex
        ? RegExp(r'^free_v1_([^_]+)_(?:last_model|bp_|cup|won_)')
        : RegExp(
            r'^(?:nanogram_run|nanogram_slot|completed_trophies|nano_cup):([^:]+)',
          );
    for (final key in prefs.getKeys()) {
      if (classic && !key.startsWith('classic_')) continue;
      final name = pattern
          .firstMatch(classic ? key.substring(8) : key)
          ?.group(1);
      if (name == null) continue;
      try {
        names.add(hex ? Uri.decodeComponent(name) : name);
      } on FormatException {
        continue;
      }
    }
    return names.toList();
  }

  Future<String?> _selectPlayer(bool hex) async {
    if (hex) await FreeStore.flushAll();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return null;
    return Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => SavedPlayersScreen(
          players: _players(prefs, hex, classic: !hex && _classic),
          hex: hex,
          classic: !hex && _classic,
        ),
      ),
    );
  }

  Future<void> _playFree({bool resume = false}) async {
    final player = resume
        ? await _selectPlayer(true)
        : await askPlayerName(context);
    if (!mounted || player == null) return;
    if (resume && !_premium) {
      final last = await FreeStore(player).lastModel();
      if (!mounted) return;
      final index = blueprints.indexWhere((b) => b.id == last);
      if (index >= 3 && !await _unlockStage(index ~/ 3 + 1, hex: true)) return;
    }
    if (!mounted) return;
    await _remember(await SharedPreferences.getInstance(), true, player);
    if (!mounted) return;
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
              onUnlockStage: (stage) => _unlockStage(stage, hex: true),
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

  // Keep the two campaigns offset and cycle the five available tracks.
  String _stageMusic(int stage) =>
      const ['game', 'game2', 'game3', 'game4', 'game5'][(stage - 1) % 5];

  void _syncAudio() => unawaited(
    GameAudio.configure(
      effects: _settings.effectsVolume,
      ambience: _inPlay || _inFree
          ? _settings.musicVolume
          : _settings.menuMusicVolume,
      playing: !_appPaused,
      track: _inFree
          ? _stageMusic(_hexStage + 1)
          : _inPlay
          ? _stageMusic(_stage)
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

  Future<void> _enter(
    bool fresh, {
    bool classic = false,
    bool hard = false,
  }) async {
    if (classic) {
      _classicHard = hard;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('classic_difficulty.nano.hard', hard);
      if (!mounted) return;
    }
    final previous = _classic;
    // Home already saved the old run. Unmount its lifecycle observer before
    // switching save namespaces, even if the player later cancels the dialog.
    if (_started && previous != classic) {
      setState(() => _started = false);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    _classic = classic;
    try {
      await _openCampaign(fresh);
    } finally {
      if (!_inPlay) _classic = previous;
    }
  }

  Future<void> _openCampaign(bool fresh) async {
    final name = fresh
        ? await askPlayerName(context)
        : await _selectPlayer(false);
    if (name == null || !mounted) return;
    final ids = <String>{};
    final slots = <String, String>{};
    String? checkpoint;
    bool hasCup = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      hasCup = prefs.getBool('${_prefix}nano_cup:$name') ?? false;
      final key = '${_prefix}completed_trophies:$name';
      ids.addAll(prefs.getStringList(key) ?? []);
      if (!_classic && !prefs.containsKey('last_player')) {
        ids.addAll(prefs.getStringList('completed_trophies') ?? []);
        await prefs.setStringList(key, ids.toList());
        for (final puzzle in kBuiltInPuzzles) {
          final old = prefs.getInt('best_score_${puzzle.id}') ?? 0;
          if (old > 0) await prefs.setInt('record:$name:${puzzle.id}', old);
        }
      }
      if (_models.every((p) => ids.contains(p.id))) {
        await _finishNano(prefs, name);
        hasCup = true;
        ids.clear();
      }
      if (!fresh) {
        checkpoint = prefs.getString('${_prefix}nanogram_run:$name');
        final savedId = PuzzleCheckpoint.extractPuzzleId(checkpoint);
        final target =
            _models
                .where(
                  (p) =>
                      p.id == savedId &&
                      PuzzleCheckpoint.tryDecode(checkpoint, p) != null,
                )
                .firstOrNull ??
            _models.where((p) => !ids.contains(p.id)).firstOrNull;
        if (!mounted) return;
        if (target != null &&
            target.stage > 1 &&
            !_premium &&
            !await _unlockStage(target.stage, hex: false)) {
          return;
        }
      }
      if (!prefs.containsKey(key)) await prefs.setStringList(key, ids.toList());
      await _remember(prefs, false, name);
      await prefs.setString('${_prefix}last_player', name);
      if (fresh) {
        await prefs.remove('${_prefix}nanogram_run:$name');
        await prefs.remove(
          '${_prefix}nanogram_slot:$name:${kBuiltInPuzzles.first.id}',
        );
      }
      for (final p in _models) {
        final data = prefs.getString('${_prefix}nanogram_slot:$name:${p.id}');
        if (data != null) slots[p.id] = data;
      }
    } on MissingPluginException {
      ids.addAll(_name == name ? _solvedIds : <String>{});
    } on PlatformException {
      if (name == _name) ids.addAll(_solvedIds);
    }
    if (!mounted) return;
    setState(() {
      if (_classic) {
        _hasClassic = true;
      } else {
        _hasDihe = true;
      }
      _name = name;
      _fresh = fresh;
      _slots = slots;
      _checkpoint = checkpoint;
      _hasCup = hasCup;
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
              title: _game,
              player: _name,
              solved: _solvedIds.length,
              total: kBuiltInPuzzles.length,
              onHome: () => _showGame(false),
              trophyAction: _hasCup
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
              canContinueNano: _hasDihe,
              classicHard: _classicHard,
              canContinueClassic: _hasClassic,
              onClassic: (fresh, hard) =>
                  _enter(fresh, classic: true, hard: hard),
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
                hard: _classic ? _classicHard : _nanogramHard,
                active: _inPlay && !_appPaused && !widget.pass.renewalDue,
                onStageChanged: _onStageChanged,
                playerName: _name,
                showCup: _showCup,
                onLiftCup: _liftCup,
                onHideCup: () {
                  if (_showCup) setState(() => _showCup = false);
                },
                checkpoint: _checkpoint,
                savedRuns: _slots,
                onRunChanged: (id, data) => _saveSlot(_name, id, data),
                onCheckpoint: (data) => _saveCheckpoint(_name, data),
                premium: _premium,
                onUnlockStage: (stage) => _unlockStage(stage, hex: false),
                initialPuzzleIndex: _fresh ? 0 : null,
                puzzles: _models,
                solvedIds: _solvedIds,
                onPuzzleSolved: _onPuzzleSolved,
              ),
            ),
        ],
      ),
    ),
  );
}
