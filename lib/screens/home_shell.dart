import 'shop_screen.dart';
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
import '../widgets/support_dialog.dart';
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
  bool _fresh = false;
  String get _collectionKey => 'completed_trophies:$_name';
  final Set<String> _solvedIds = {};
  bool _inPlay = false;
  bool _shopping = false;
  Future<void> _openShop() async {
    if (_shopping) return;
    setState(() => _shopping = true);
    try {
      await ShopScreen.open(context);
    } finally {
      if (mounted) setState(() => _shopping = false);
    }
  }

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
  int _cupPoints = 0;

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
        if (!mounted) return;
        if (renewed) {
          await PremiumAccess.showSuccess(context, renewal: true);
        } else {
          await widget.pass.declineRenewal();
        }
      } finally {
        _offering = false;
      }
    });
  }

  Future<void> _support() async {
    if (_offering || _premium || widget.pass.renewalDue || !mounted) return;
    _offering = true;
    final pause = _inPlay;
    if (pause) setState(() => _shopping = true);
    try {
      final choice = await showSupportDialog(context);
      if (!mounted || _premium || choice == SupportChoice.skip) return;
      if (choice == SupportChoice.premium) {
        await _requestPremium();
        return;
      }
      final nav = Navigator.of(context);
      final loading = DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(c.tr('Reklam yükleniyor…', 'Loading ad…')),
                ),
              ],
            ),
          ),
        ),
      );
      unawaited(nav.push(loading));
      var result = RewardResult.unavailable;
      try {
        result = await widget.watchAd?.call() ?? RewardResult.unavailable;
        if (mounted && result == RewardResult.earned && !_premium) {
          await widget.pass.grantReward();
        }
      } catch (_) {
        result = RewardResult.unavailable;
      } finally {
        if (nav.mounted && loading.isActive) nav.removeRoute(loading);
      }
      if (!mounted) return;
      if (result == RewardResult.earned && _premium) {
        await PremiumAccess.showSuccess(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result == RewardResult.skipped
                  ? context.tr('Video tamamlanmadı.', 'Video incomplete.')
                  : context.tr(
                      'Reklam ödülü şu an alınamıyor. Oyuna devam edebilirsin.',
                      'Reward unavailable. You can keep playing.',
                    ),
            ),
          ),
        );
      }
    } finally {
      _offering = false;
      if (mounted && pause) setState(() => _shopping = false);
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
      _hasCup = false;
      _cupPoints = 0;
      _solvedIds.clear();
      _runNumber++;
    }
  });

  Future<void> _loadCollection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || _started) return;
      _name = _players(prefs, false).firstOrNull ?? '';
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

  Future<void> _saveCollection({int? cupPoints}) async {
    final player = _name;
    final key = _collectionKey;
    final ids = _solvedIds.toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (cupPoints != null) {
        await _finishNano(prefs, player, cupPoints);
      } else {
        await prefs.setStringList(key, ids);
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  Future<void> _finishNano(
    SharedPreferences prefs,
    String player,
    int points,
  ) async {
    await prefs.setInt('nano_cup:$player:score', points);
    await prefs.setBool('nano_cup:$player', true);
    await prefs.remove('nanogram_run:$player');
    for (final p in kBuiltInPuzzles) {
      await prefs.remove('nanogram_slot:$player:${p.id}');
    }
    await prefs.setStringList('completed_trophies:$player', []);
  }

  bool get _wonAll => kBuiltInPuzzles.every((p) => _solvedIds.contains(p.id));

  void _onPuzzleSolved(String id) {
    if (_solvedIds.contains(id)) return;
    setState(() => _solvedIds.add(id));
    unawaited(_saveCollection());
  }

  void _liftCup(int points) {
    if (!_wonAll) return;
    setState(() {
      _cupPoints = points;
      _showCup = true;
      _hasCup = true;
      _solvedIds.clear();
      _slots = {};
      _checkpoint = null;
    });
    unawaited(_saveCollection(cupPoints: points));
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

  String _playerIndex(bool hex) =>
      hex ? 'saved_players:hex' : 'saved_players:nano';

  Future<void> _remember(
    SharedPreferences prefs,
    bool hex,
    String player,
  ) async {
    // Older installations sometimes only stored a last-player pointer.
    final players = {player, ..._players(prefs, hex)};
    await prefs.setStringList(_playerIndex(hex), players.toList());
  }

  List<String> _players(SharedPreferences prefs, bool hex) {
    final names = <String>{};
    final last = prefs.getString(hex ? 'free_player' : 'last_player');
    if (last != null && last.isNotEmpty) names.add(last);
    names.addAll(prefs.getStringList(_playerIndex(hex)) ?? const []);
    final pattern = hex
        ? RegExp(r'^free_v1_([^_]+)_(?:last_model|bp_|cup|won_)')
        : RegExp(
            r'^(?:nanogram_run|nanogram_slot|completed_trophies|nano_cup):([^:]+)',
          );
    for (final key in prefs.getKeys()) {
      final name = pattern.firstMatch(key)?.group(1);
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
        builder: (_) =>
            SavedPlayersScreen(players: _players(prefs, hex), hex: hex),
      ),
    );
  }

  Future<void> _playFree({bool resume = false}) async {
    final player = resume
        ? await _selectPlayer(true)
        : await askPlayerName(context);
    if (!mounted || player == null) return;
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
              onSupport: _support,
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

  Future<void> _enter(bool fresh) async {
    final name = fresh
        ? await askPlayerName(context)
        : await _selectPlayer(false);
    if (name == null || !mounted) return;
    final ids = <String>{};
    final slots = <String, String>{};
    String? checkpoint;
    bool hasCup = false;
    int cupPoints = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      hasCup = prefs.getBool('nano_cup:$name') ?? false;
      // Older saves kept the final model record but no trophy score.
      final lastBest =
          prefs.getInt('record:$name:${kBuiltInPuzzles.last.id}') ?? 0;
      cupPoints = prefs.getInt('nano_cup:$name:score') ?? lastBest;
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
      if (kBuiltInPuzzles.every((p) => ids.contains(p.id))) {
        cupPoints = lastBest;
        await _finishNano(prefs, name, cupPoints);
        hasCup = true;
        ids.clear();
      }
      if (!fresh) {
        checkpoint = prefs.getString('nanogram_run:$name');
      }
      if (!prefs.containsKey(key)) await prefs.setStringList(key, ids.toList());
      await _remember(prefs, false, name);
      await prefs.setString('last_player', name);
      if (fresh) {
        await prefs.remove('nanogram_run:$name');
        await prefs.remove('nanogram_slot:$name:${kBuiltInPuzzles.first.id}');
      }
      for (final p in kBuiltInPuzzles) {
        final data = prefs.getString('nanogram_slot:$name:${p.id}');
        if (data != null) slots[p.id] = data;
      }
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
      _checkpoint = checkpoint;
      _hasCup = hasCup;
      _cupPoints = cupPoints;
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
              onShop: _openShop,
              onSupport: _premium ? null : _support,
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
              canContinueNano: _started || _name.isNotEmpty,
              canContinueHex: _freeName?.isNotEmpty ?? false,
              nanogramHard: _nanogramHard,
              hexHard: _hexHard,
              onDifficultyChanged: _setDifficulty,
              solvedIds: _solvedIds,
              onContinue: () => _enter(false),
              pass: widget.pass,
              onPremium: _requestPremium,
              onSupport: _support,
              onFreeContinue: () => _playFree(resume: true),
              onNewGame: () => _enter(true),
              onFreeMode: _playFree,
            ),
          ),
          if (_started)
            TickerMode(
              enabled: _inPlay && !_shopping,
              child: PuzzleScreen(
                key: ValueKey(_runNumber),
                hard: _nanogramHard,
                active:
                    _inPlay &&
                    !_shopping &&
                    !_appPaused &&
                    !widget.pass.renewalDue,
                onStageChanged: _onStageChanged,
                playerName: _name,
                showCup: _showCup,
                cupPoints: _cupPoints,
                onLiftCup: _liftCup,
                onHideCup: () {
                  if (_showCup) setState(() => _showCup = false);
                },
                checkpoint: _checkpoint,
                savedRuns: _slots,
                onRunChanged: (id, data) => _saveSlot(_name, id, data),
                onCheckpoint: (data) => _saveCheckpoint(_name, data),
                premium: _premium,
                onSupport: _support,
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
