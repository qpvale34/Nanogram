import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/records.dart';

void main() {
  group('NanoRecords', () {
    test('tracks personal best time per level without regressing', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final save = Campaign(prefs);
      final records = NanoRecords(save);

      expect(records.best(1), isNull);

      records.win(level: 1, seconds: 45);
      expect(records.best(1), 45);

      records.win(level: 1, seconds: 60);
      expect(records.best(1), 45);

      records.win(level: 1, seconds: 32);
      expect(records.best(1), 32);
    });

    test('daily streak avoids double credit on same date', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final save = Campaign(prefs);
      final records = NanoRecords(save);

      records.win(level: 1, seconds: 40, daily: 20260315);
      records.win(level: 1, seconds: 25, daily: 20260315);

      expect(records.streak(20260315), 1);
      expect(records.bestStreak, 1);
      expect(records.best(1), isNull);
    });

    test(
      'daily streak handles month, year, leap-year, and DST boundaries',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final save = Campaign(prefs);
        final records = NanoRecords(save);

        // Year boundary
        records.win(level: 1, seconds: 30, daily: 20251231);
        records.win(level: 1, seconds: 30, daily: 20260101);
        expect(records.streak(20260101), 2);
        expect(records.streak(20260102), 2);
        expect(records.streak(20260103), 0);

        // Leap-year Feb -> Mar boundary
        records.win(level: 1, seconds: 30, daily: 20240229);
        records.win(level: 1, seconds: 30, daily: 20240301);
        expect(records.streak(20240301), 2);

        // DST transition (March & November)
        records.win(level: 1, seconds: 30, daily: 20260308);
        records.win(level: 1, seconds: 30, daily: 20260309);
        expect(records.streak(20260309), 2);
        expect(records.bestStreak, 2);
      },
    );

    test('persists records per player', () async {
      SharedPreferences.setMockInitialValues({'last_player': 'ada'});
      final prefs = await SharedPreferences.getInstance();
      final save = Campaign(prefs);
      final records = NanoRecords(save);

      records.win(level: 3, seconds: 50);
      records.win(level: 3, seconds: 20, daily: 20260501);

      expect(prefs.getInt('nanodoku_records:${save.key}:best:3'), 50);
      expect(prefs.getInt('nanodoku_records:${save.key}:daily_streak'), 1);
    });
  });
}
