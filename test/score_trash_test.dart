import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/services/game_data_reset.dart';
import 'package:reklam_getirisi_uygulamasi/services/score_trash.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ScoreTrash', () {
    test('move and list isolate nanogram and hex records', () async {
      SharedPreferences.setMockInitialValues({
        'record:ADA:heart': 320,
        'hex_record:ADA:house': 480,
      });

      final t0 = DateTime.utc(2026, 1, 1, 12, 0, 0);
      await ScoreTrash.move('record:ADA:heart', now: t0);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('record:ADA:heart'), isFalse);
      expect(prefs.getInt('hex_record:ADA:house'), 480);

      var items = await ScoreTrash.list(now: t0);
      expect(items, hasLength(1));
      expect(items.first.key, 'record:ADA:heart');
      expect(items.first.score, 320);
      expect(items.first.deletedAt, t0);

      final t1 = t0.add(const Duration(minutes: 5));
      await ScoreTrash.move('hex_record:ADA:house', now: t1);

      expect(prefs.containsKey('hex_record:ADA:house'), isFalse);

      items = await ScoreTrash.list(now: t1);
      expect(items, hasLength(2));
      final byKey = {for (final item in items) item.key: item};
      expect(byKey['record:ADA:heart']?.score, 320);
      expect(byKey['record:ADA:heart']?.deletedAt, t0);
      expect(byKey['hex_record:ADA:house']?.score, 480);
      expect(byKey['hex_record:ADA:house']?.deletedAt, t1);
    });

    test('30-day exact expiry removes items at exactly 30 days', () async {
      SharedPreferences.setMockInitialValues({
        'record:ADA:heart': 210,
      });

      final deletedAt = DateTime.utc(2026, 1, 1, 0, 0, 0);
      await ScoreTrash.move('record:ADA:heart', now: deletedAt);

      final justBeforeExpiry = deletedAt.add(
        const Duration(days: 29, hours: 23, minutes: 59, seconds: 59),
      );
      final beforeItems = await ScoreTrash.list(now: justBeforeExpiry);
      expect(beforeItems, hasLength(1));
      expect(beforeItems.first.key, 'record:ADA:heart');

      final exactExpiry = deletedAt.add(const Duration(days: 30));
      final expiredItems = await ScoreTrash.list(now: exactExpiry);
      expect(expiredItems, isEmpty);
    });

    test('restore keeps higher replay best and removes item from trash', () async {
      SharedPreferences.setMockInitialValues({
        'record:ADA:heart': 300,
        'hex_record:ADA:house': 500,
      });

      final t0 = DateTime.utc(2026, 2, 1, 10, 0, 0);
      await ScoreTrash.move('record:ADA:heart', now: t0);
      await ScoreTrash.move('hex_record:ADA:house', now: t0);

      final prefs = await SharedPreferences.getInstance();
      // Simulate replay: nanogram gets a higher score, hex gets a lower score.
      await prefs.setInt('record:ADA:heart', 450);
      await prefs.setInt('hex_record:ADA:house', 250);

      final items = await ScoreTrash.list(now: t0);
      final nanoItem = items.firstWhere((e) => e.key == 'record:ADA:heart');
      final hexItem = items.firstWhere((e) => e.key == 'hex_record:ADA:house');

      await ScoreTrash.restore(nanoItem, now: t0);
      await ScoreTrash.restore(hexItem, now: t0);

      expect(prefs.getInt('record:ADA:heart'), 450);
      expect(prefs.getInt('hex_record:ADA:house'), 500);
      expect(await ScoreTrash.list(now: t0), isEmpty);
    });

    test('purge permanently deletes item without restoring', () async {
      SharedPreferences.setMockInitialValues({
        'record:ADA:heart': 190,
      });

      final t0 = DateTime.utc(2026, 3, 1, 8, 0, 0);
      await ScoreTrash.move('record:ADA:heart', now: t0);

      final items = await ScoreTrash.list(now: t0);
      expect(items, hasLength(1));

      await ScoreTrash.purge(items.first);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('record:ADA:heart'), isFalse);
      expect(await ScoreTrash.list(now: t0), isEmpty);
    });

    test('GameDataReset.clear isolates nanogram and hex trash', () async {
      SharedPreferences.setMockInitialValues({
        'record:ADA:heart': 310,
        'hex_record:ADA:house': 620,
      });

      final t0 = DateTime.utc(2026, 4, 1, 12, 0, 0);
      await ScoreTrash.move('record:ADA:heart', now: t0);
      await ScoreTrash.move('hex_record:ADA:house', now: t0);

      await GameDataReset.clear(hex: false);

      var items = await ScoreTrash.list(now: t0);
      expect(items.map((e) => e.key).toList(), ['hex_record:ADA:house']);

      await GameDataReset.clear(hex: true);

      items = await ScoreTrash.list(now: t0);
      expect(items, isEmpty);
    });
  });
}
