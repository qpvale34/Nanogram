import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/language.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import 'campaign.dart';
import 'cat.dart';
import 'collection.dart';
import 'quests.dart';
import 'options.dart';
import 'screen.dart';
import 'records.dart';

class IslandMap extends StatefulWidget {
  const IslandMap({super.key});
  @override
  State<IslandMap> createState() => _IslandMapState();
}

class _IslandMapState extends State<IslandMap> with WidgetsBindingObserver {
  Campaign? _save;
  int _index = 0;
  bool _playing = false;
  bool _paused = false;
  late GameSettings _settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _save = Campaign(prefs);
        _index = Island.of(_save!.unlocked).index;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settings = GameSettingsScope.of(context);
    _audio();
  }

  void _audio() => GameAudio.configure(
    effects: _settings.effectsVolume,
    ambience: _playing ? _settings.musicVolume : _settings.menuMusicVolume,
    playing: !_paused,
    track: _playing
        ? const ['game', 'game2', 'game3', 'game4', 'game5'][_index % 5]
        : 'menu',
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    _audio();
    if (!_paused && mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _paused = true;
    _audio();
    super.dispose();
  }

  Future<void> _open({int? replay, bool daily = false}) async {
    if (_playing) return;
    _playing = true;
    GameFeedback.button(context);
    _audio();
    final date = daily ? Campaign.day(DateTime.now()) : null;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => NanodokuScreen(replay: replay, daily: date),
      ),
    );
    if (!mounted) return;
    _playing = false;
    setState(() {
      if (!daily && replay == null) _index = Island.of(_save!.unlocked).index;
    });
    _audio();
  }

  void _select(int next) {
    if (next < 0 || next >= islands.length) return;
    GameFeedback.button(context);
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final save = _save;
    if (save == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final island = islands[_index];
    final current = save.unlocked;
    final locked = current < island.first;
    final complete = current > island.last;
    final endless = complete && island == islands.last;
    final finished = (current - island.first).clamp(0, island.count);
    final today = DateTime.now();
    final date = Campaign.day(today);
    final journal = CatJournal(save);
    final done = journal.completed(today);
    final dailyDone = save.dailyWon(date);
    final streak = NanoRecords(save).streak(date);
    final tint = island.tint;
    const navy = Color(0xff071524);
    return Scaffold(
      backgroundColor: navy,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.45),
            radius: .96,
            colors: [Color.lerp(navy, tint, .24)!, navy],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final hero = (box.maxHeight * .30).clamp(134.0, 266.0);
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: box.maxHeight,
                    minWidth: box.maxWidth,
                  ),
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 480),
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.pets_rounded, color: tint),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'NANODOKU',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2,
                                    fontSize: 19,
                                  ),
                                ),
                              ),
                              IconButton(
                                key: const ValueKey('nano_records'),
                                icon: const Icon(Icons.leaderboard_rounded),
                                tooltip: context.tr(
                                  'İstatistikler',
                                  'Statistics',
                                ),
                                onPressed: () => showNanoRecords(context, save),
                              ),
                              IconButton(
                                onPressed: () => showNanoOptions(context),
                                tooltip: context.tr('Ayarlar', 'Settings'),
                                icon: const Icon(Icons.tune_rounded),
                              ),
                            ],
                          ),
                          Text(
                            context.tr(
                              'ADA ${_index + 1} / 6',
                              'ISLAND ${_index + 1} / 6',
                            ),
                            style: TextStyle(
                              color: tint,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                            ),
                          ),
                          Text(
                            island.name(context),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 27,
                            ),
                          ),
                          GestureDetector(
                            onHorizontalDragEnd: (d) {
                              if ((d.primaryVelocity ?? 0).abs() > 80) {
                                _select(
                                  _index + (d.primaryVelocity! < 0 ? 1 : -1),
                                );
                              }
                            },
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: context.tr(
                                    'Önceki ada',
                                    'Previous island',
                                  ),
                                  onPressed: _index == 0
                                      ? null
                                      : () => _select(_index - 1),
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    size: 30,
                                  ),
                                ),
                                Expanded(
                                  child: AnimatedSwitcher(
                                    duration: _settings.reducedMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 240),
                                    child: IslandPortrait(
                                      key: ValueKey(_index),
                                      island: island,
                                      height: hero,
                                      charm: locked ? 0 : journal.charm,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: context.tr(
                                    'Sonraki ada',
                                    'Next island',
                                  ),
                                  onPressed: _index == islands.length - 1
                                      ? null
                                      : () => _select(_index + 1),
                                  icon: const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 30,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            locked
                                ? context.tr(
                                    'Önce ${island.first - 1}. bölümü bitir',
                                    'Finish level ${island.first - 1} first',
                                  )
                                : '${island.cat}   ·   $finished / ${island.count} ${context.tr("bölüm", "levels")}',
                            style: TextStyle(
                              color: tint,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              key: const ValueKey('nano_play'),
                              onPressed: locked || complete && !endless
                                  ? () => _select(Island.of(current).index)
                                  : () => _open(),
                              style: FilledButton.styleFrom(
                                backgroundColor: tint,
                                foregroundColor: navy,
                                minimumSize: const Size(0, 54),
                              ),
                              icon: Icon(
                                locked
                                    ? Icons.turn_left_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(
                                locked || complete && !endless
                                    ? context.tr(
                                        'Aktif adaya dön',
                                        'Back to active island',
                                      )
                                    : endless
                                    ? context.tr(
                                        'Sonsuz • $current',
                                        'Endless • $current',
                                      )
                                    : context.tr(
                                        'Oyna  •  Bölüm $current',
                                        'Play  •  Level $current',
                                      ),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            key: const ValueKey('nano_daily'),
                            onPressed: () => _open(daily: true),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 46),
                              foregroundColor: const Color(0xffffd58a),
                            ),
                            icon: Icon(
                              dailyDone
                                  ? Icons.task_alt_rounded
                                  : Icons.calendar_month_rounded,
                            ),
                            label: Text(
                              streak > 0
                                  ? context.tr(
                                      'Günün bulmacası · $streak gün seri',
                                      'Daily puzzle · $streak day streak',
                                    )
                                  : '${context.tr("Günün bulmacası", "Daily puzzle")}   ·   ${date % 100}.${date ~/ 100 % 100}',
                            ),
                          ),
                          Wrap(
                            alignment: WrapAlignment.spaceEvenly,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton.icon(
                                key: const ValueKey('nano_collection'),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xffffd58a),
                                ),
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => CatCollection(journal),
                                    ),
                                  );
                                  if (mounted) setState(() {});
                                },
                                icon: Icon(
                                  done == 3
                                      ? Icons.task_alt_rounded
                                      : Icons.pets_rounded,
                                  size: 19,
                                ),
                                label: Text(
                                  context.tr(
                                    'Kedi evi · $done/3',
                                    'Cat house · $done/3',
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                key: const ValueKey('nano_tutorial'),
                                style: TextButton.styleFrom(
                                  foregroundColor: tint,
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => const NanoTutorial(),
                                  ),
                                ),
                                icon: const Icon(Icons.school_rounded),
                                label: Text(
                                  context.tr('Nasıl oynanır?', 'How to play'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          LayoutBuilder(
                            builder: (_, limits) {
                              final cols = limits.maxWidth < 335 ? 5 : 6;
                              final width =
                                  (limits.maxWidth - (cols - 1) * 7) / cols;
                              return Wrap(
                                spacing: 7,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  for (
                                    int level = island.first;
                                    level <= island.last;
                                    level++
                                  )
                                    SizedBox(
                                      width: width,
                                      height: 56,
                                      child: Material(
                                        color: level == current
                                            ? tint
                                            : const Color(0xff162c40),
                                        borderRadius: BorderRadius.circular(15),
                                        child: InkWell(
                                          key: ValueKey('nano_level_$level'),
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          onTap: level > current
                                              ? null
                                              : () => _open(
                                                  replay: level < current
                                                      ? level
                                                      : null,
                                                ),
                                          child: Center(
                                            child: level > current
                                                ? const Icon(
                                                    Icons.lock_outline_rounded,
                                                    size: 18,
                                                    color: Colors.white38,
                                                  )
                                                : Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        '$level',
                                                        style: TextStyle(
                                                          color:
                                                              level == current
                                                              ? navy
                                                              : Colors.white,
                                                          fontSize: 17,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                      if (level < current)
                                                        StarRating(
                                                          stars: save.stars(
                                                            level,
                                                          ),
                                                          size: 11,
                                                        ),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 13),
                          Text(
                            context.tr(
                              '3 yıldız için hatasız ve ipucusuz çöz.',
                              'Solve without mistakes or hints for 3 stars.',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
