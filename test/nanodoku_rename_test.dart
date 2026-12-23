import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/league.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('rename guest owner keeps empty ID, progress, and score', () async {
    final prefs = await SharedPreferences.getInstance();
    final league = League(Campaign(prefs));
    league.record(level: 1, stars: 3);

    expect(league.rename('  Misket  '), isTrue);
    expect(league.save.player, isEmpty);
    expect(league.save.displayName, 'Misket');
    expect(prefs.getString(Campaign.ownerKey), 'Misket');
    expect(league.points, 300);
    expect(league.save.stars(1), 3);
  });

  test('rename named profile uses nanodoku_league alias and preserves ID/progress/score', () async {
    final prefs = await SharedPreferences.getInstance();
    final root = League(Campaign(prefs));
    expect(root.add('Ada'), isTrue);

    final ada = League(Campaign(prefs));
    expect(ada.save.player, 'Ada');
    ada.record(level: 1, stars: 2);
    ada.record(level: 2, stars: 3);

    expect(ada.rename('Zeynep'), isTrue);
    expect(ada.save.player, 'Ada');
    expect(ada.save.key, 'nanodoku_v1:Ada');
    expect(ada.save.displayName, 'Zeynep');
    expect(prefs.getString('nanodoku_league:alias:Ada'), 'Zeynep');
    expect(ada.points, 500);
    expect(ada.save.stars(1), 2);
    expect(ada.save.stars(2), 3);
  });

  test(
    'rename and add reject duplicate display names and immutable IDs',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final root = League(Campaign(prefs));
      expect(root.add('Ada'), isTrue);
      expect(root.add('Bora'), isTrue);

      final ada = League(Campaign.forPlayer(prefs, 'Ada'));
      expect(ada.rename('Zeynep'), isTrue);

      final bora = League(Campaign.forPlayer(prefs, 'Bora'));
      expect(bora.rename('zeynep'), isFalse);
      expect(bora.rename('ada'), isFalse);
      expect(bora.rename('Player 1'), isFalse);
      expect(bora.rename('Oyuncu 1'), isFalse);
      expect(bora.rename('bad:name'), isFalse);
      expect(bora.rename(''), isFalse);
      expect(bora.rename('12345678901234567'), isFalse);

      expect(root.add('Zeynep'), isFalse);
      expect(root.add('Ada'), isFalse);

      // Same profile can keep or update its own name.
      expect(ada.rename('Zeynep'), isTrue);
      expect(ada.rename('Ada'), isTrue);
    },
  );
}
