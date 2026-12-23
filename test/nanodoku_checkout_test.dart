import 'package:flutter/material.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium.dart';

void main() {
  testWidgets('Shop test purchase equips a single cat and can be reset', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final save = Campaign(await SharedPreferences.getInstance());
    await tester.pumpWidget(MaterialApp(home: PremiumPage(save)));
    await tester.pumpAndSettle();
    Future<void> tap(String id) async {
      final target = find.byKey(ValueKey(id));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('nano_cat_1');
    await tap('shop_test_buy');
    final access = PremiumAccess(save);
    expect(access.has('nano_cat_1'), isTrue);
    expect(access.has('nano_cat_2'), isFalse);
    expect(access.active, isFalse);
    await tap('shop_reset_tests');
    expect(access.has('nano_cat_1'), isFalse);
    expect(save.unlocked, 1);
  });

  testWidgets(
    'Deleting a player mid-game returns home without recreating the deleted board',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'last_player': 'Ada',
        'nanodoku_league:players': <String>['Ada', 'Ali'],
        'nanodoku_v1:Ada': <String>['1', 'm2'],
        'nanodoku_v1:Ali': <String>['1'],
        'nanodoku_league:days:nanodoku_v1:Ada': <String>['20261224'],
        PremiumAccess.playKey: <String>['nano_earring_5'],
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(const Nanogram3DApp.nanodoku());
      await tester.pumpAndSettle();
      Future<void> tap(String id) async {
        final target = find.byKey(ValueKey(id));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('nano_enter');
      await tap('nano_play');
      expect(find.textContaining('150'), findsWidgets);
      await tap('game_settings');
      await tap('nano_delete_player');
      await tap('nano_confirm_delete');
      expect(find.byKey(const ValueKey('nano_enter')), findsOneWidget);
      expect(prefs.getString('last_player'), 'Ali');
      expect(prefs.containsKey('nanodoku_v1:Ada'), isFalse);
      expect(prefs.getStringList(PremiumAccess.playKey), ['nano_earring_5']);
    },
  );
}
