import 'dart:async';

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../viewer/glb_3d_viewer.dart';

enum ChallengeMode { sprint, memory }

enum _GamePhase { ready, playing, paused, finished }

class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({super.key, required this.player, required this.mode});

  final String player;
  final ChallengeMode mode;

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen>
    with WidgetsBindingObserver {
  static const int _sprintDurationSeconds = 45;
  static const int _initialLives = 3;
  static const List<OreType> _allOres = OreType.values;

  final Random _random = Random();

  _GamePhase _phase = _GamePhase.ready;
  int _score = 0;
  int _bestScore = 0;
  int _streak = 0;
  int _bestStreak = 0;
  List<String> _leaderboard = const [];

  // Sprint state
  int _secondsLeft = _sprintDurationSeconds;
  Timer? _sprintTimer;
  OreType _targetOre = OreType.ruby;
  List<OreType> _sprintBoard = const [];
  int? _sprintFlashIndex;
  bool _sprintFlashCorrect = true;

  // Memory state
  int _lives = _initialLives;
  int _memoryRound = 1;
  List<OreType> _memoryGrid = const [];
  List<int> _memorySequence = const [];
  int _memoryInputIndex = 0;
  bool _isShowingSequence = false;
  int? _highlightedMemoryIndex;
  int _sequenceToken = 0;

  String get _prefsKey => 'challenge:${widget.mode.name}:${widget.player}';

  Color get _accentColor => widget.mode == ChallengeMode.sprint
      ? const Color(0xFF00F5D4)
      : const Color(0xFFB565FF);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initBoards();
    _loadScores();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _phase == _GamePhase.playing) {
      _togglePause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sprintTimer?.cancel();
    _sequenceToken++;
    super.dispose();
  }

  void _initBoards() {
    _sprintBoard = _generateSprintBoard();
    _targetOre = _sprintBoard[_random.nextInt(_sprintBoard.length)];
    _memoryGrid = _allOres.take(9).toList(growable: false);
  }

  List<OreType> _generateSprintBoard() {
    final List<OreType> pool = [];
    for (int i = 0; i < 16; i++) {
      pool.add(_allOres[i % _allOres.length]);
    }
    pool.shuffle(_random);
    return pool;
  }

  Future<void> _loadScores() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final prefix = 'challenge:${widget.mode.name}:';
    final entries = [
      for (final key in prefs.getKeys())
        if (key.startsWith(prefix) && prefs.get(key) is int)
          (key.substring(prefix.length), prefs.getInt(key)!),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    setState(() {
      _leaderboard = [
        for (final row in entries.take(10)) '${row.$1} · ${row.$2}',
      ];
      _bestScore = prefs.getInt(_prefsKey) ?? 0;
    });
  }

  Future<void> _saveScore(int score) async {
    final key = _prefsKey;
    final prefs = await SharedPreferences.getInstance();
    if (score > (prefs.getInt(key) ?? 0)) await prefs.setInt(key, score);
    if (mounted) await _loadScores();
  }

  Future<void> _triggerFeedback(String cue) async {
    try {
      await GameFeedback.block(context);
    } catch (_) {
      // Safe fallback when GameSettingsScope is absent in isolated tests.
    }
    await GameAudio.play(cue);
  }

  void _startGame() {
    _sprintTimer?.cancel();
    _sequenceToken++;
    setState(() {
      _phase = _GamePhase.playing;
      _score = 0;
      _streak = 0;
      _bestStreak = 0;
      _secondsLeft = _sprintDurationSeconds;
      _lives = _initialLives;
      _memoryRound = 1;
      _memoryInputIndex = 0;
      _highlightedMemoryIndex = null;
      _sprintFlashIndex = null;
      _initBoards();
    });
    _triggerFeedback('menu_click');

    if (widget.mode == ChallengeMode.sprint) {
      _startSprintTimer();
    } else {
      _startMemoryRound();
    }
  }

  void _startSprintTimer() {
    _sprintTimer?.cancel();
    _sprintTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _phase != _GamePhase.playing) return;
      if (_secondsLeft <= 1) {
        timer.cancel();
        _finishGame();
      } else {
        setState(() {
          _secondsLeft--;
        });
      }
    });
  }

  Future<void> _startMemoryRound() async {
    final token = ++_sequenceToken;
    final seqLen = _memoryRound + 1;
    final seq = List<int>.generate(
      seqLen,
      (_) => _random.nextInt(_memoryGrid.length),
    );
    setState(() {
      _memorySequence = seq;
      _memoryInputIndex = 0;
      _isShowingSequence = true;
      _highlightedMemoryIndex = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 350));
    for (final idx in seq) {
      if (!mounted || token != _sequenceToken || _phase != _GamePhase.playing) {
        return;
      }
      setState(() => _highlightedMemoryIndex = idx);
      await GameAudio.play('snap');
      await Future<void>.delayed(const Duration(milliseconds: 460));
      if (!mounted || token != _sequenceToken || _phase != _GamePhase.playing) {
        return;
      }
      setState(() => _highlightedMemoryIndex = null);
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }

    if (!mounted || token != _sequenceToken || _phase != _GamePhase.playing) {
      return;
    }
    setState(() {
      _isShowingSequence = false;
    });
  }

  void _togglePause() {
    if (_phase == _GamePhase.playing) {
      _sprintTimer?.cancel();
      _sequenceToken++;
      setState(() {
        _phase = _GamePhase.paused;
        _highlightedMemoryIndex = null;
      });
    } else if (_phase == _GamePhase.paused) {
      setState(() {
        _phase = _GamePhase.playing;
      });
      if (widget.mode == ChallengeMode.sprint) {
        _startSprintTimer();
      } else if (_isShowingSequence) {
        _startMemoryRound();
      }
    }
  }

  void _finishGame() {
    _sprintTimer?.cancel();
    _sequenceToken++;
    setState(() {
      _phase = _GamePhase.finished;
      _isShowingSequence = false;
      _highlightedMemoryIndex = null;
    });
    _saveScore(_score);
    GameAudio.play('win_chimes');
  }

  void _onSprintTap(int index) {
    if (_phase != _GamePhase.playing) return;
    final tapped = _sprintBoard[index];
    final isCorrect = tapped == _targetOre;

    if (isCorrect) {
      _triggerFeedback('snap');
      final nextStreak = _streak + 1;
      final points = 10 + (nextStreak * 2);
      final nextBoard = _generateSprintBoard();
      final nextTarget = nextBoard[_random.nextInt(nextBoard.length)];
      setState(() {
        _score += points;
        _streak = nextStreak;
        if (nextStreak > _bestStreak) _bestStreak = nextStreak;
        _sprintFlashIndex = index;
        _sprintFlashCorrect = true;
        _sprintBoard = nextBoard;
        _targetOre = nextTarget;
      });
    } else {
      _triggerFeedback('fail_explosion');
      setState(() {
        _score = max(0, _score - 5);
        _streak = 0;
        _secondsLeft = max(0, _secondsLeft - 2);
        _sprintFlashIndex = index;
        _sprintFlashCorrect = false;
      });
      if (_secondsLeft <= 0) {
        _finishGame();
      }
    }
  }

  void _onMemoryTap(int index) {
    if (_phase != _GamePhase.playing || _isShowingSequence) return;
    final expected = _memorySequence[_memoryInputIndex];

    if (index == expected) {
      _triggerFeedback('snap');
      setState(() {
        _highlightedMemoryIndex = index;
      });
      Future<void>.delayed(const Duration(milliseconds: 160), () {
        if (mounted && _highlightedMemoryIndex == index) {
          setState(() => _highlightedMemoryIndex = null);
        }
      });

      final nextInput = _memoryInputIndex + 1;
      if (nextInput >= _memorySequence.length) {
        final nextStreak = _streak + 1;
        final roundPoints = _memoryRound * 20 + nextStreak * 5;
        setState(() {
          _score += roundPoints;
          _streak = nextStreak;
          if (nextStreak > _bestStreak) _bestStreak = nextStreak;
          _memoryRound++;
        });
        _startMemoryRound();
      } else {
        setState(() {
          _memoryInputIndex = nextInput;
        });
      }
    } else {
      _triggerFeedback('fail_explosion');
      final remainingLives = _lives - 1;
      setState(() {
        _lives = remainingLives;
        _streak = 0;
      });
      if (remainingLives <= 0) {
        _finishGame();
      } else {
        _startMemoryRound();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.mode == ChallengeMode.sprint
        ? 'Maden Sprinti'
        : 'Maden Hafızası';

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(title),
                _buildStatsBar(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                    child: widget.mode == ChallengeMode.sprint
                        ? _buildSprintBody()
                        : _buildMemoryBody(),
                  ),
                ),
              ],
            ),
            if (_phase != _GamePhase.playing) _buildOverlay(title),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          _NeonIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Geri',
            color: _accentColor,
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    shadows: [
                      Shadow(
                        color: _accentColor.withValues(alpha: 0.6),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
                Text(
                  widget.player,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _accentColor.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (_phase == _GamePhase.playing || _phase == _GamePhase.paused)
            _NeonIconButton(
              icon: _phase == _GamePhase.paused
                  ? Icons.play_arrow_rounded
                  : Icons.pause_rounded,
              tooltip: _phase == _GamePhase.paused ? 'Devam Et' : 'Duraklat',
              color: _accentColor,
              onTap: _togglePause,
            ),
        ],
      ),
    );
  }

  Widget _buildStatsBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          _StatChip(label: 'SKOR', value: '$_score', color: _accentColor),
          const SizedBox(width: 6),
          _StatChip(
            label: 'EN İYİ',
            value: '$_bestScore',
            color: const Color(0xFFFFD166),
          ),
          const SizedBox(width: 6),
          if (widget.mode == ChallengeMode.sprint)
            _StatChip(
              label: 'SÜRE',
              value: '${_secondsLeft}s',
              color: _secondsLeft <= 10
                  ? const Color(0xFFFF5C8A)
                  : const Color(0xFF64DFDF),
            )
          else
            _StatChip(
              label: 'CAN',
              value: '$_lives/$_initialLives',
              color: _lives <= 1
                  ? const Color(0xFFFF5C8A)
                  : const Color(0xFF64DFDF),
            ),
        ],
      ),
    );
  }

  Widget _buildSprintBody() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF131A2E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _accentColor.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: _accentColor.withValues(alpha: 0.16),
                blurRadius: 14,
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: TrophyOreIcon(ore: _targetOre),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HEDEF MADEN',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      _targetOre.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Seri x$_streak',
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _sprintBoard.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final ore = _sprintBoard[index];
                  final isFlashed = _sprintFlashIndex == index;
                  final borderColor = isFlashed
                      ? (_sprintFlashCorrect
                            ? const Color(0xFF00F5D4)
                            : const Color(0xFFFF5C8A))
                      : Colors.white12;

                  return GestureDetector(
                    onTap: () => _onSprintTap(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141B30),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: borderColor,
                          width: isFlashed ? 2 : 1,
                        ),
                      ),
                      child: TrophyOreIcon(ore: ore),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMemoryBody() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF131A2E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _accentColor.withValues(alpha: 0.45)),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Tur $_memoryRound • Dizi: ${_memorySequence.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                _isShowingSequence ? 'İzle...' : 'Sıra Sende!',
                style: TextStyle(
                  color: _isShowingSequence
                      ? const Color(0xFFFFD166)
                      : _accentColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _memoryGrid.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (context, index) {
                  final ore = _memoryGrid[index];
                  final isHighlighted = _highlightedMemoryIndex == index;
                  return GestureDetector(
                    onTap: () => _onMemoryTap(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isHighlighted
                            ? _accentColor.withValues(alpha: 0.28)
                            : const Color(0xFF141B30),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isHighlighted ? _accentColor : Colors.white12,
                          width: isHighlighted ? 2.5 : 1,
                        ),
                        boxShadow: isHighlighted
                            ? [
                                BoxShadow(
                                  color: _accentColor.withValues(alpha: 0.55),
                                  blurRadius: 16,
                                ),
                              ]
                            : const [],
                      ),
                      child: TrophyOreIcon(ore: ore),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverlay(String title) {
    final isReady = _phase == _GamePhase.ready;
    final isPaused = _phase == _GamePhase.paused;

    final rulesText = widget.mode == ChallengeMode.sprint
        ? '45 saniyede hedef madeni bul ve dokun. Seri yaptıkça ekstra puan kazan; yanlış seçim puan ve süre kaybettirir.'
        : 'Parlayan maden sırasını dikkatle izle ve aynı sırayla tekrar et. Her turda dizi uzar, toplam 3 canın var.';

    return Container(
      color: const Color(0xCC060912),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF11182B),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _accentColor.withValues(alpha: 0.6)),
            boxShadow: [
              BoxShadow(
                color: _accentColor.withValues(alpha: 0.22),
                blurRadius: 24,
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isReady
                      ? title
                      : (isPaused ? 'Oyun Duraklatıldı' : 'Oyun Bitti'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (isReady)
                  Text(
                    rulesText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  )
                else ...[
                  Text(
                    'Skor: $_score • En İyi: $_bestScore',
                    style: TextStyle(
                      color: _accentColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_bestStreak > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'En İyi Seri: x$_bestStreak',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
                if (_leaderboard.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'En İyi 10 Skor',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: List.generate(_leaderboard.length, (i) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '#${i + 1} ${_leaderboard[i]}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        child: const Text('Geri'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isPaused ? _togglePause : _startGame,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accentColor,
                          foregroundColor: const Color(0xFF071019),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: Text(
                          isReady
                              ? 'Başla'
                              : (isPaused ? 'Devam Et' : 'Tekrar Oyna'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NeonIconButton extends StatelessWidget {
  const _NeonIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFF141B30),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF131A2E),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
