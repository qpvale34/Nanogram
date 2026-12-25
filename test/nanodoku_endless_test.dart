import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/board.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/quests.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/shop_catalog.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium_access.dart';

void main() {
  test('Endless companions unlock every 12 levels and rotate without resetting stars', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save = Campaign.forPlayer(prefs, 'Ada');
    final journal = CatJournal(save);
    expect(companionAt(48), 5);
    expect(catRoster.length, 12);
    for (int i = 6; i < 12; i++) {
      final level = 49 + (i - 6) * 12;
      await prefs.setStringList(save.key, ['${level - 1}']);
      expect(journal.owns(i), isFalse);
      await prefs.setStringList(save.key, ['$level']);
      expect(journal.owns(i), isTrue);
      expect(companionAt(level), i);
      expect(companionAt(level + 11), i);
      expect(expeditionStep(level), 0);
      expect(expeditionStep(level + 11), 11);
      expect(shopIds, contains('nano_cat_$i'));
    }
    await prefs.setStringList(save.key, ['121']);
    expect(companionAt(121), 6);
    expect(expedition(121), 6);
    expect(journal.owns(11), isTrue);
    expect(save.campaignStars, 48);
  });

  test(
    'Buying Sakura early works independently of progress and other players',
    () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final save = Campaign.forPlayer(p, 'Ada');
      final item = shopItems.firstWhere((i) => i.id == 'nano_cat_11');
      expect(item.owned(save), isFalse);
      expect(await PremiumAccess(save).simulate(item.id), isTrue);
      CatJournal(save).choose(11);
      expect(CatJournal(save).favorite, 11);
      expect(save.unlocked, 1);
      expect(item.owned(Campaign.forPlayer(p, 'Ali')), isFalse);
    },
  );

  test(
    'Two complete companion cycles still produce distinct forced solutions',
    () {
      final seen = <String>{};
      for (int level = 49; level < 193; level++) {
        final b = NanodokuBoard.forLevel(level);
        expect(seen.add(b.regions.join(',')), isTrue);
        final found = <int>{};
        for (int n = 0; n < b.size; n++) {
          final move = b.hint(found)!;
          expect(b.isCat(move.cell), isTrue);
          expect(found.add(move.cell), isTrue);
        }
      }
    },
  );
}
