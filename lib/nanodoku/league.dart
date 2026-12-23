import 'campaign.dart';

/// Offline, shared-device scores. Each player's best stars remain authoritative.
class League {
  League(this.save);
  final Campaign save;
  static const _roster = 'nanodoku_league:players';
  static const dailyBonus = 150;

  String get _days => 'nanodoku_league:days:${save.key}';
  List<String> get _wins => save.prefs.getStringList(_days) ?? [];
  int get points => save.totalStars * 100 + _wins.length * dailyBonus;

  int record({required int level, required int stars, int? daily}) {
    if (daily != null) {
      final wins = _wins;
      if (save.dailyWon(daily) || wins.contains('$daily')) return 0;
      save.prefs.setStringList(_days, [...wins, '$daily']);
      save.prefs.setInt('won:${save.dailyKey}', daily);
      return dailyBonus;
    }
    final prior = save.stars(level);
    if (stars <= prior) return 0;
    save.complete(level, stars);
    return (stars - prior) * 100;
  }

  Set<String> get _profiles => {
    save.player,
    ...?save.prefs.getStringList(_roster),
    for (final key in save.prefs.getKeys())
      if (key.startsWith('nanodoku_v1:')) key.substring('nanodoku_v1:'.length),
  };

  Map<String, int> get scores => {
    for (final p in _profiles)
      p: League(Campaign.forPlayer(save.prefs, p)).points,
  };

  static List<String> sorted(Map<String, int> totals) =>
      totals.keys.toList()..sort((a, b) {
        final delta = totals[b]!.compareTo(totals[a]!);
        return delta != 0 ? delta : a.compareTo(b);
      });

  List<String> get players => sorted(scores);
  int rank(String player) {
    final totals = scores;
    return 1 + totals.values.where((value) => value > totals[player]!).length;
  }

  bool add(String name) {
    final id = name.trim();
    final ids = _profiles;
    if (id.isEmpty ||
        id.length > 16 ||
        id.contains(':') ||
        const {'oyuncu 1', 'player 1'}.contains(id.toLowerCase()) ||
        ids.any((p) => p.toLowerCase() == id.toLowerCase())) {
      return false;
    }
    save.prefs.setStringList(_roster, [...ids, id]);
    save.prefs.setString('last_player', id);
    return true;
  }

  void select(String player) {
    if (_profiles.contains(player)) {
      save.prefs.setStringList(_roster, _profiles.toList());
      save.prefs.setString('last_player', player);
    }
  }
}
