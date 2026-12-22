import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/quests.dart';

void main() {
  test('mixed wins, repeat/reload, and year rollover', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final day1 = DateTime(2026, 12, 31);
    final day2 = DateTime(2027, 1, 1);

    final journal = CatJournal(Campaign(prefs));
    expect(journal.yarn, 0);
    expect(journal.completed(day1), 0);

    expect(journal.record(day1, flawless: false, unaided: false), 1);
    expect(journal.completed(day1), 1);
    expect(journal.yarn, 1);

    expect(journal.record(day1, flawless: true, unaided: true), 2);
    expect(journal.completed(day1), 3);
    expect(journal.yarn, 3);

    expect(journal.record(day1, flawless: true, unaided: true), 0);
    expect(journal.yarn, 3);

    final reloaded = CatJournal(Campaign(prefs));
    expect(reloaded.yarn, 3);
    expect(reloaded.completed(day1), 3);
    expect(reloaded.record(day1, flawless: true, unaided: true), 0);

    expect(reloaded.completed(day2), 0);
    expect(reloaded.record(day2, flawless: false, unaided: false), 1);
    expect(reloaded.completed(day2), 1);
    expect(reloaded.yarn, 4);
  });

  test('player separation', () async {
    SharedPreferences.setMockInitialValues({'last_player': 'A'});
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime(2026, 5, 10);

    final a = CatJournal(Campaign(prefs));
    expect(a.record(now, flawless: true, unaided: true), 3);
    a.choose(0);
    a.equip(1);

    await prefs.setString('last_player', 'B');
    final b = CatJournal(Campaign(prefs));
    expect(b.yarn, 0);
    expect(b.completed(now), 0);
    expect(b.favorite, isNull);
    expect(b.charm, 0);
  });

  test('cat and charm unlocks and invalid items', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime(2026, 6, 1);

    final journal = CatJournal(Campaign(prefs));
    expect(journal.favorite, isNull);
    journal.choose(1);
    expect(journal.favorite, isNull);
    journal.choose(-1);
    journal.choose(99);
    expect(journal.favorite, isNull);

    journal.choose(0);
    expect(journal.favorite, 0);
    journal.choose(null);
    expect(journal.favorite, isNull);

    expect(journal.charm, 0);
    journal.equip(1);
    journal.equip(-1);
    journal.equip(99);
    expect(journal.charm, 0);

    expect(journal.record(now, flawless: true, unaided: true), 3);
    journal.equip(1);
    expect(journal.charm, 1);
    journal.equip(0);
    expect(journal.charm, 0);

    await prefs.setStringList('nanodoku_v1:', ['7']);
    final lv7 = CatJournal(Campaign(prefs));
    lv7.choose(1);
    expect(lv7.favorite, 1);
  });
}
