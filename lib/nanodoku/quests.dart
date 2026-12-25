import 'campaign.dart';
import 'premium_access.dart';

/// One local calendar day per player. Save rewards and their claim bits together.
class CatJournal {
  CatJournal(this.save) : _key = 'nanodoku_journal:progress:${save.key}';
  final Campaign save;
  final String _key;
  static const costs = [0, 3, 6, 12, 21, 36, 0];

  List<int> get _progress {
    final raw = save.prefs.getStringList(_key);
    if (raw == null || raw.length != 3) return [0, 0, 0];
    return raw.map((s) => int.tryParse(s) ?? 0).toList();
  }

  // Absent = not offered, false = offered, true = one permanent bonus.
  // Keep the bonus separate from the daily task counter and its reset.
  String get _support => 'nanodoku_journal:support:${save.key}';
  bool get supportOffered => save.prefs.containsKey(_support);
  Future<bool> markSupportOffered() async =>
      supportOffered || await save.prefs.setBool(_support, false);
  Future<bool> grantSupportBonus() => save.prefs.setBool(_support, true);
  int get yarn => _progress[2] + (save.prefs.getBool(_support) == true ? 1 : 0);

  int _mask(DateTime now, List<int> data) =>
      data[0] == Campaign.day(now) ? data[1] : 0;

  List<bool> tasks(DateTime now) {
    final bits = _mask(now, _progress);
    return [
      for (final goal in [1, 2, 4]) (bits & goal) != 0,
    ];
  }

  int completed(DateTime now) => tasks(now).where((done) => done).length;

  int record(DateTime now, {required bool flawless, required bool unaided}) {
    final data = _progress;
    final day = Campaign.day(now);
    if (day < data[0]) return 0;
    final before = _mask(now, data);
    final after = before | 1 | (flawless ? 2 : 0) | (unaided ? 4 : 0);
    final gained = [
      1,
      2,
      4,
    ].where((bit) => ((after ^ before) & bit) != 0).length;
    if (gained > 0) {
      save.prefs.setStringList(_key, ['$day', '$after', '${data[2] + gained}']);
    }
    return gained;
  }

  bool _bought(String kind, int index) {
    final access = PremiumAccess(save);
    return access.active || access.has('nano_${kind}_$index');
  }

  bool owns(int index) =>
      index >= 0 &&
      index < catRoster.length &&
      (save.unlocked >= catRoster[index].first || _bought('cat', index));
  int? get favorite {
    final pick = save.prefs.getInt('nanodoku_journal:cat:${save.key}');
    return pick != null && owns(pick) ? pick : null;
  }

  void choose(int? index) {
    if (index == null) {
      save.prefs.remove('nanodoku_journal:cat:${save.key}');
    } else if (owns(index)) {
      save.prefs.setInt('nanodoku_journal:cat:${save.key}', index);
    }
  }

  bool canEquip(int index) =>
      index >= 0 &&
      index < costs.length &&
      (yarn >= costs[index] || _bought('charm', index));
  int get charm {
    final pick = save.prefs.getInt('nanodoku_journal:charm:${save.key}') ?? 0;
    return canEquip(pick) ? pick : 0;
  }

  void equip(int index) {
    if (canEquip(index)) {
      save.prefs.setInt('nanodoku_journal:charm:${save.key}', index);
    }
  }

  bool canEquipWings(int index) => switch (index) {
    0 || 1 => true,
    2 || 5 => _bought('wing', index),
    3 => yarn >= 9 || _bought('wing', 3),
    4 => yarn >= 18 || _bought('wing', 4),
    _ => false,
  };
  int get mask => PremiumAccess(save).mask;

  int get wings {
    final pick = save.prefs.getInt('nanodoku_journal:wings:${save.key}') ?? 0;
    return canEquipWings(pick) ? pick : 0;
  }

  void equipWings(int index) {
    if (canEquipWings(index)) {
      save.prefs.setInt('nanodoku_journal:wings:${save.key}', index);
    }
  }

  static const earringCount = 6;

  bool canEquipEarrings(int index) =>
      index == 0 ||
      (index > 0 && index < earringCount && _bought('earring', index));

  int get earrings {
    final pick =
        save.prefs.getInt('nanodoku_journal:earrings:${save.key}') ?? 0;
    return canEquipEarrings(pick) ? pick : 0;
  }

  void equipEarrings(int index) {
    if (canEquipEarrings(index)) {
      save.prefs.setInt('nanodoku_journal:earrings:${save.key}', index);
    }
  }
}
