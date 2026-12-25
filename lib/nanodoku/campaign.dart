import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/language.dart';

String playerName(BuildContext context, String id) =>
    id.isEmpty ? context.tr('Oyuncu 1', 'Player 1') : id;

class Island {
  const Island(this.first, this.last, this.cat, this.tr, this.en, this.tint);
  final int first, last;
  final String cat, tr, en;
  final Color tint;
  String name(BuildContext context) => context.tr(tr, en);
  int get index => islands.indexOf(this);
  String get portrait => 'assets/nanodoku/stage_$index.png';
  int get count => last - first + 1;
  static Island of(int level) =>
      islands.firstWhere((i) => level <= i.last, orElse: () => islands.last);
}

const islands = [
  Island(1, 6, 'Misket', 'Filiz Adası', 'Sprout Isle', Color(0xff6ce8d2)),
  Island(7, 12, 'Bulut', 'Buz Limanı', 'Frost Harbor', Color(0xff79caff)),
  Island(
    13,
    18,
    'Tarçın',
    'Kehribar Vadisi',
    'Amber Valley',
    Color(0xffffae70),
  ),
  Island(19, 27, 'Boncuk', 'Kiraz Bahçesi', 'Cherry Garden', Color(0xffffa0ce)),
  Island(28, 36, 'Luna', 'Ay Kulesi', 'Moon Tower', Color(0xffbda2ff)),
  Island(37, 48, 'Sultan', 'Altın Saray', 'Golden Palace', Color(0xffffd568)),
];

// The trophy stays at the end of the original six islands. After it, each
// expedition has a new companion and 12 fresh, level-seeded boards.
const expeditionLength = 12;
const _visitors = [
  ('Mocha', Color(0xffecc999)),
  ('Şimşek', Color(0xffc3f583)),
  ('Vanilya', Color(0xff99dcff)),
  ('Benek', Color(0xffffbe73)),
  ('Pus', Color(0xff99cefa)),
  ('Sakura', Color(0xffffadde)),
];

final catRoster = [
  for (final i in islands) (cat: i.cat, first: i.first, tint: i.tint),
  for (var i = 0; i < _visitors.length; i++)
    (
      cat: _visitors[i].$1,
      first: islands.last.last + 1 + i * expeditionLength,
      tint: _visitors[i].$2,
    ),
];

int expedition(int level) =>
    (level - islands.last.last - 1) ~/ expeditionLength;
int expeditionStep(int level) =>
    (level - islands.last.last - 1) % expeditionLength;
int companionAt(int level) => level <= islands.last.last
    ? Island.of(level).index
    : islands.length + expedition(level) % _visitors.length;

/// Keep the existing player's save and an independent, replaceable daily slot.
class Campaign {
  Campaign(SharedPreferences prefs)
    : this.forPlayer(prefs, prefs.getString('last_player') ?? '');
  Campaign.forPlayer(this.prefs, this.player) : key = 'nanodoku_v1:$player';
  final String player;

  // Keep the original empty storage ID stable for existing saves.
  static const ownerKey = 'nanodoku_league:owner';
  static String aliasKey(String player) =>
      player.isEmpty ? ownerKey : 'nanodoku_league:alias:$player';
  String get displayName => prefs.getString(aliasKey(player)) ?? player;
  String label(BuildContext context) => playerName(context, displayName);
  final SharedPreferences prefs;
  final String key;
  String get dailyKey => 'nanodoku_daily:$key';
  String get _scores => 'nanodoku_stars:$key:';
  int get current {
    final raw = prefs.getStringList(key)?.firstOrNull;
    final level = int.tryParse(raw ?? '') ?? 1;
    return level < 1 ? 1 : level;
  }

  int stars(int level) =>
      prefs.getInt('$_scores$level') ?? (level < current ? 1 : 0);
  // Legacy saves grant one star for earlier stages without a score entry.
  int get campaignStars => List.generate(
    islands.last.last,
    (i) => stars(i + 1),
  ).fold<int>(0, (a, b) => a + b);

  int get totalStars {
    final prior = current - 1;
    var total = prior;
    for (final k in prefs.getKeys()) {
      if (!k.startsWith(_scores)) continue;
      final level = int.tryParse(k.substring(_scores.length));
      if (level != null && level > 0) {
        total += stars(level) - (level <= prior ? 1 : 0);
      }
    }
    return total;
  }

  int get unlocked => current + (stars(current) > 0 ? 1 : 0);
  void complete(int level, int score) {
    if (score > stars(level)) prefs.setInt('$_scores$level', score);
  }

  static int day(DateTime now) => now.year * 10000 + now.month * 100 + now.day;
  bool dailyWon(int date) => prefs.getInt('won:$dailyKey') == date;
}

class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.stars, required this.size});
  final int stars;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('$stars yıldız', '$stars stars'),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < 3; i++)
            Icon(
              i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
              color: const Color(0xffffcf75),
              size: size,
            ),
        ],
      ),
    ),
  );
}
