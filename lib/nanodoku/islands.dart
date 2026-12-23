import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/language.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import 'campaign.dart';
import 'award.dart';
import 'lobby.dart';
import 'premium.dart';
import 'shop_billing.dart';
import 'cat.dart';
import 'collection.dart';
import 'quests.dart';
import 'standings.dart';
import 'league.dart';
import 'motion.dart';
import 'route_bar.dart';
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
  int _pets = 0;
  bool _playing = false, _inside = false;
  bool _paused = false;
  late GameSettings _settings;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ShopBilling.instance.addListener(_shopUpdated);
    ShopBilling.instance.refresh();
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

  void _shopUpdated() {
    if (mounted && !ShopBilling.instance.busy) setState(() {});
  }

  void _audio() => GameAudio.configure(
    effects: _settings.effectsVolume,
    ambience: _playing ? _settings.musicVolume : _settings.menuMusicVolume,
    playing: !_paused,
    track: _playing
        ? (_index.isEven ? 'nano_garden' : 'nano_moon')
        : 'nano_menu',
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    _audio();
    if (!_paused && mounted) {
      ShopBilling.instance.refresh();
      setState(() {});
    }
  }

  @override
  void dispose() {
    ShopBilling.instance.removeListener(_shopUpdated);
    WidgetsBinding.instance.removeObserver(this);
    _paused = true;
    _audio();
    super.dispose();
  }

  Future<void> _open({int? replay, bool daily = false}) async {
    if (_playing) return;
    _playing = true;
    GameFeedback.button(context, cue: 'nano_tap');
    _audio();
    final date = daily ? Campaign.day(DateTime.now()) : null;
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => NanodokuScreen(replay: replay, daily: date),
      ),
    );
    if (!mounted) return;
    _playing = false;
    if (deleted == true) {
      _afterDeletion();
    } else {
      setState(() {
        if (!daily && replay == null) _index = Island.of(_save!.unlocked).index;
      });
    }
    _audio();
  }

  void _afterDeletion() {
    setState(() {
      _inside = false;
      _save = Campaign(_save!.prefs);
      _index = Island.of(_save!.unlocked).index;
      _pets = 0;
    });
  }

  Future<void> _settingsPage() async {
    final save = _save!;
    final deleted = await showNanoOptions(context, save);
    if (!mounted) return;
    if (deleted) {
      _afterDeletion();
    } else {
      _refreshPlayer(save);
    }
  }

  Future<void> _standings(League league) async {
    GameFeedback.button(context, cue: 'nano_tap');
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => Standings(league)),
    );
    if (!mounted) return;
    _refreshPlayer(league.save);
  }

  void _refreshPlayer(Campaign save) {
    final updated = Campaign(save.prefs);
    setState(() {
      if (updated.player != save.player) {
        _save = updated;
        _index = Island.of(updated.unlocked).index;
      }
    });
  }

  Future<void> _enter({bool create = false}) async {
    final save = _save!;
    GameFeedback.button(context, cue: 'nano_tap');
    if (create || save.displayName.isEmpty) {
      final accepted = await requestPlayer(
        context,
        League(save),
        first: save.displayName.isEmpty,
      );
      if (!mounted || !accepted) return;
    }
    setState(() {
      _save = Campaign(save.prefs);
      _index = Island.of(_save!.unlocked).index;
      _inside = true;
    });
  }

  Future<void> _visit(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) setState(() {});
  }

  void _home() => setState(() => _inside = false);

  void _select(int next) {
    if (next < 0 || next >= islands.length) return;
    GameFeedback.button(context, cue: 'nano_tap');
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final save = _save;
    if (save == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_inside) {
      return NanoLobby(
        save,
        enter: () => _enter(),
        create: () => _enter(create: true),
        settings: _settingsPage,
        players: () => _standings(League(save)),
        collection: () => _visit(CatCollection(CatJournal(save))),
        premium: () => _visit(PremiumPage(save)),
      );
    }
    final island = islands[_index];
    final current = save.unlocked;
    final league = League(save);
    final totals = league.scores;
    final pts = totals[save.player]!;
    final rank = 1 + totals.values.where((score) => score > pts).length;
    final player = showPlayerName(save)
        ? save.label(context)
        : context.tr('Oyuncu', 'Player');
    final islandStars = List.generate(
      island.count,
      (i) => save.stars(island.first + i),
    ).fold<int>(0, (a, b) => a + b);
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
    final premium = PremiumAccess(save);
    final tint = premium.themeIndex == 0 ? island.tint : premium.accent;
    final navy = premium.background;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _home();
      },
      child: Scaffold(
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
                final hero = (box.maxHeight * .25).clamp(134.0, 266.0);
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
                                IconButton(
                                  key: const ValueKey('nano_home'),
                                  tooltip: context.tr('Ana menü', 'Main menu'),
                                  icon: Icon(
                                    Icons.arrow_back_rounded,
                                    color: tint,
                                  ),
                                  onPressed: _home,
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: FittedBox(
                                    alignment: Alignment.centerLeft,
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'NANODOKU',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2,
                                        fontSize: 19,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  key: const ValueKey('nano_premium'),
                                  tooltip: 'Premium Shop',
                                  onPressed: () => _visit(PremiumPage(save)),
                                  icon: const Icon(
                                    Icons.diamond_rounded,
                                    color: Color(0xffffd58a),
                                  ),
                                ),
                                IconButton(
                                  key: const ValueKey('nano_settings'),
                                  onPressed: _settingsPage,
                                  tooltip: context.tr('Ayarlar', 'Settings'),
                                  icon: const Icon(Icons.tune_rounded),
                                ),
                              ],
                            ),
                            Material(
                              color: Colors.white.withValues(alpha: .07),
                              borderRadius: BorderRadius.circular(16),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      key: const ValueKey('nano_league'),
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => _standings(league),
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          8,
                                          0,
                                          8,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.emoji_events_rounded,
                                              color: Color(0xffffd58a),
                                              size: 22,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '#$rank  $player',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  Text(
                                                    context.tr(
                                                      'Sıralama',
                                                      'Ranks',
                                                    ),
                                                    style: TextStyle(
                                                      color: tint,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Flexible(
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  context.tr(
                                                    '$pts puan',
                                                    '$pts pts',
                                                  ),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xffffd58a),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              color: tint,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  ScoreActions(league),
                                ],
                              ),
                            ),
                            IslandRouteBar(
                              current: current,
                              selected: _index,
                              onSelect: _select,
                            ),
                            Text(
                              context.tr(
                                'ADA ${_index + 1} / 6    ·    BÖLÜM ${island.first}–${island.last}',
                                'ISLAND ${_index + 1} / 6    ·    LEVELS ${island.first}–${island.last}',
                              ),
                              style: TextStyle(
                                color: tint,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.3,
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
                                      duration: quietMotion(context)
                                          ? Duration.zero
                                          : const Duration(milliseconds: 240),
                                      child: Reaction(
                                        Beat.arrival,
                                        key: ValueKey(_index),
                                        child: Semantics(
                                          button: true,
                                          label: context.tr('Sev', 'Pet'),
                                          child: GestureDetector(
                                            key: const ValueKey('nano_pet'),
                                            onTap: () {
                                              GameAudio.play(
                                                'nano_voice_${island.index}',
                                              );
                                              setState(() => _pets++);
                                            },
                                            child: Reaction(
                                              Beat.rescue,
                                              key: ValueKey(_pets),
                                              seed: _pets,
                                              child: IslandPortrait(
                                                mask: locked ? 0 : journal.mask,
                                                earrings: locked
                                                    ? 0
                                                    : journal.earrings,
                                                wings: locked
                                                    ? 0
                                                    : journal.wings,
                                                island: island,
                                                height: hero,
                                                charm: locked
                                                    ? 0
                                                    : journal.charm,
                                              ),
                                            ),
                                          ),
                                        ),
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
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    locked
                                        ? context.tr(
                                            'Önce ${island.first - 1}. bölümü bitir',
                                            'Finish level ${island.first - 1} first',
                                          )
                                        : complete
                                        ? context.tr(
                                            '${island.cat} kurtuldu · $finished/${island.count}',
                                            '${island.cat} rescued · $finished/${island.count}',
                                          )
                                        : context.tr(
                                            '${island.cat} · $finished/${island.count} bölüm bitti',
                                            '${island.cat} · $finished/${island.count} cleared',
                                          ),
                                    style: TextStyle(
                                      color: tint,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.star_rounded,
                                  color: Color(0xffffcf75),
                                  size: 19,
                                ),
                                Text(
                                  '$islandStars/${island.count * 3}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            TweenAnimationBuilder<double>(
                              key: ValueKey('meter_$_index'),
                              tween: Tween(
                                begin: 0,
                                end: finished / island.count,
                              ),
                              duration: quietMotion(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 600),
                              curve: Curves.easeOutCubic,
                              builder: (_, value, _) => LinearProgressIndicator(
                                value: value,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(6),
                                color: tint,
                                backgroundColor: Colors.white12,
                              ),
                            ),
                            const SizedBox(height: 13),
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
                            if (current > islands.last.last)
                              TextButton.icon(
                                key: const ValueKey('nano_trophy'),
                                onPressed: () =>
                                    AwardPage.open(context, save, trophy: true),
                                icon: Image.asset(
                                  'assets/nanodoku/paw_cup.png',
                                  width: 32,
                                  height: 32,
                                ),
                                label: Text(
                                  context.tr(
                                    'Altın Pati kupam',
                                    'My Golden Paw',
                                  ),
                                  style: const TextStyle(
                                    color: Color(0xffffd77c),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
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
                                  onPressed: () =>
                                      _visit(CatCollection(journal)),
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
                                  key: const ValueKey('nano_records'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: tint,
                                  ),
                                  onPressed: () =>
                                      showNanoRecords(context, save),
                                  icon: const Icon(
                                    Icons.workspace_premium_rounded,
                                    size: 19,
                                  ),
                                  label: Text(
                                    context.tr(
                                      'Kayıtlar ve rozetler',
                                      'Records & badges',
                                    ),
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
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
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
                                                  ? Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Text(
                                                          '$level',
                                                          style:
                                                              const TextStyle(
                                                                color: Colors
                                                                    .white60,
                                                                fontSize: 14,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                        ),
                                                        const Icon(
                                                          Icons
                                                              .lock_outline_rounded,
                                                          size: 12,
                                                          color: Colors.white38,
                                                        ),
                                                      ],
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
      ),
    );
  }
}
