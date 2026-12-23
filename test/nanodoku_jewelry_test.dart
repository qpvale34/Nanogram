import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/quests.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('earrings persist per profile and ignore invalid values', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final p1 = CatJournal(Campaign.forPlayer(prefs, 'p1'));
    final p2 = CatJournal(Campaign.forPlayer(prefs, 'p2'));

    expect(p1.earrings, 0);
    expect(p2.earrings, 0);

    for (var id = 0; id < CatJournal.earringCount; id++) {
      p1.equipEarrings(id);
      expect(p1.earrings, id);
      expect(p2.earrings, 0);
    }

    p2.equipEarrings(3);
    expect(p2.earrings, 3);
    expect(p1.earrings, 5);

    p1.equipEarrings(-1);
    expect(p1.earrings, 5);

    p1.equipEarrings(6);
    expect(p1.earrings, 5);

    await prefs.setInt('nanodoku_journal:earrings:nanodoku_v1:p2', 99);
    expect(p2.earrings, 0);
  });
}
