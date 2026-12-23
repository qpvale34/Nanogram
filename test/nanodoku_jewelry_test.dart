import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium_access.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/quests.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('earrings persist per profile, gate behind purchase/bundle, and ignore invalid values', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save1 = Campaign.forPlayer(prefs, 'p1');
    final save2 = Campaign.forPlayer(prefs, 'p2');
    final p1 = CatJournal(save1);
    final p2 = CatJournal(save2);

    expect(p1.earrings, 0);
    expect(p2.earrings, 0);

    for (var id = 1; id < CatJournal.earringCount; id++) {
      expect(p1.canEquipEarrings(id), isFalse);
      p1.equipEarrings(id);
      expect(p1.earrings, 0);
    }

    await PremiumAccess(save1).simulate('nano_earring_2');
    expect(p1.canEquipEarrings(2), isTrue);
    expect(p1.canEquipEarrings(3), isFalse);
    p1.equipEarrings(2);
    expect(p1.earrings, 2);
    p1.equipEarrings(3);
    expect(p1.earrings, 2);

    expect(p2.canEquipEarrings(2), isFalse);
    p2.equipEarrings(2);
    expect(p2.earrings, 0);

    await PremiumAccess(save2).simulate('nano_bundle_0');
    for (var id = 0; id < CatJournal.earringCount; id++) {
      expect(p2.canEquipEarrings(id), isTrue);
    }
    p2.equipEarrings(5);
    expect(p2.earrings, 5);

    await prefs.setInt('nanodoku_journal:earrings:${save1.key}', 3);
    expect(p1.earrings, 0);
    await prefs.setInt('nanodoku_journal:earrings:${save1.key}', 99);
    expect(p1.earrings, 0);
  });
}
