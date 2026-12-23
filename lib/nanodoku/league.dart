import 'dart:convert';

import 'campaign.dart';

/// Offline, shared-device scores. Each player's best stars remain authoritative.
class League {
  League(this.save);
  final Campaign save;
  static const _roster = 'nanodoku_league:players';
  static const dailyBonus = 150;

  String get _days => 'nanodoku_league:days:${save.key}';
  List<String> get _wins => save.prefs.getStringList(_days) ?? [];
  // Preserve scores on devices that started a new scoring round in older builds.
  String get _roundKey => 'nanodoku_league:round:${save.key}';
  Map<String, int>? get _round {
    final raw = save.prefs.getString(_roundKey);
    if (raw == null) return null;
    return (jsonDecode(raw) as Map<String, dynamic>).cast<String, int>();
  }

  /// Remove only this immutable profile ID, including the original empty ID.
  /// Store-wide Play ownership and device settings are deliberately separate.
  Future<void> deletePlayer() async {
    final prefs = save.prefs;
    final remaining = _profiles..remove(save.player);
    final id = save.key;
    final exact = {
      id,
      save.dailyKey,
      'won:${save.dailyKey}',
      _days,
      _roundKey,
      Campaign.aliasKey(save.player),
      'nanodoku_league:showName:$id',
    };
    final prefixes = [
      'nanodoku_stars:$id:',
      'nanodoku_records:$id:',
      'nanodoku_premium:$id:',
    ];
    final keys = prefs
        .getKeys()
        .where(
          (key) =>
              exact.contains(key) ||
              prefixes.any(key.startsWith) ||
              (key.startsWith('nanodoku_journal:') && key.endsWith(':$id')),
        )
        .toList();
    final results = await Future.wait(keys.map(prefs.remove));
    if (results.contains(false)) {
      throw StateError('Profile data could not be removed');
    }
    final rosterSaved = remaining.isEmpty
        ? await prefs.remove(_roster)
        : await prefs.setStringList(_roster, remaining.toList());
    if (!rosterSaved) throw StateError('Profile list could not be saved');
    if ((prefs.getString('last_player') ?? '') == save.player) {
      final switched = remaining.isEmpty
          ? await prefs.remove('last_player')
          : await prefs.setString('last_player', remaining.first);
      if (!switched) throw StateError('Profile switch failed');
    }
  }

  int get points {
    final round = _round;
    if (round == null) return save.totalStars * 100 + _wins.length * dailyBonus;
    final days = round.remove('days') ?? 0;
    return round.values.fold<int>(0, (a, b) => a + b) * 100 +
        (_wins.length - days) * dailyBonus;
  }

  int record({required int level, required int stars, int? daily}) {
    if (daily != null) {
      final wins = _wins;
      if (save.dailyWon(daily) || wins.contains('$daily')) return 0;
      save.prefs.setStringList(_days, [...wins, '$daily']);
      save.prefs.setInt('won:${save.dailyKey}', daily);
      return dailyBonus;
    }
    final round = _round;
    final prior = round == null ? save.stars(level) : round['$level'] ?? 0;
    if (stars <= prior) return 0;
    save.complete(level, stars);
    if (round != null) {
      round['$level'] = stars;
      save.prefs.setString(_roundKey, jsonEncode(round));
    }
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

  bool _validName(String id) =>
      id.isNotEmpty &&
      id.length <= 16 &&
      !id.contains(':') &&
      !const {'oyuncu 1', 'player 1'}.contains(id.toLowerCase());

  bool _taken(String id, {String? except}) {
    final lower = id.toLowerCase();
    for (final p in _profiles) {
      if (p == except) continue;
      if (p.toLowerCase() == lower) return true;
      if (Campaign.forPlayer(save.prefs, p).displayName.toLowerCase() ==
          lower) {
        return true;
      }
    }
    return false;
  }

  bool add(String name, {bool nameGuest = false}) {
    final id = name.trim();
    final ids = _profiles;
    if (!_validName(id) ||
        save.prefs.getString(Campaign.ownerKey)?.toLowerCase() ==
            id.toLowerCase() ||
        _taken(id)) {
      return false;
    }
    if (nameGuest && save.displayName.isEmpty) {
      save.prefs.setString(Campaign.ownerKey, id);
      return true;
    }
    save.prefs.setStringList(_roster, [...ids, id]);
    save.prefs.setString('last_player', id);
    return true;
  }

  bool rename(String name) {
    final id = name.trim();
    if (!_validName(id) || _taken(id, except: save.player)) return false;
    save.prefs.setString(Campaign.aliasKey(save.player), id);
    return true;
  }

  void select(String player) {
    if (_profiles.contains(player)) {
      save.prefs.setStringList(_roster, _profiles.toList());
      save.prefs.setString('last_player', player);
    }
  }
}
