import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/services/studio_shop.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:reklam_getirisi_uygulamasi/services/premium_pass.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'still_menu.dart';

void main() {
  stillMenu();
  testWidgets(
    'Premium Shop bundle grants 12 items and revocation preserves individual purchases',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final messenger = tester.binding.defaultBinaryMessenger;
      var owned = ['studio_reef'];
      var pending = ['bench_jade'];
      var buys = 0;
      messenger.setMockMethodCallHandler(StudioShop.channel, (call) async {
        if (call.method == 'prices') {
          return {'premium_unlock': '₺229', 'bench_copper': '₺25'};
        }
        if (call.method == 'buy') {
          buys++;
          return 'cancelled';
        }
        return {'owned': owned, 'pending': pending};
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(StudioShop.channel, null),
      );
      final shop = StudioShop();
      addTearDown(shop.dispose);
      final pass = PremiumPass();
      addTearDown(pass.dispose);
      shop.addListener(() => pass.syncBundle(shop.hasBundle));
      await shop.refresh(prices: true);
      expect(shop.remaining, 11);
      await shop.buy(Studio.bundle, '₺229');
      expect(buys, 0);
      pending = ['premium_unlock'];
      await shop.refresh();
      await shop.buy(Studio.benchCopper, '₺25');
      expect(buys, 0);
      expect(pass.active, isFalse);
      pending = [];
      owned = ['studio_reef', 'premium_unlock'];
      await shop.refresh();
      expect(shop.remaining, 0);
      expect(pass.permanent, isTrue);
      await shop.select(Studio.reef);
      await shop.select(Studio.benchCopper);
      await shop.select(Studio.clockGold);
      await shop.refresh();
      expect(shop.selected, Studio.reef);
      expect(shop.bench, Studio.benchCopper);
      expect(shop.clock, Studio.clockGold);
      owned = ['studio_reef'];
      await shop.refresh();
      expect(pass.permanent, isFalse);
      expect(shop.selected, Studio.reef);
      expect(shop.bench, Studio.benchStandard);
      expect(shop.clock, Studio.clockStandard);
    },
  );

  testWidgets('Support is optional and disappears for rewarded players', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var calls = 0;
    Future<void> tap(String id) async {
      final target = find.byKey(ValueKey(id));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      Nanogram3DApp(
        watchAd: () async =>
            ++calls == 1 ? RewardResult.skipped : RewardResult.earned,
      ),
    );
    await tester.pumpAndSettle();
    await tap('menu_settings_button');
    await tap('settings_support');
    expect(
      tester.getCenter(find.byKey(const ValueKey('support_premium'))).dx,
      lessThan(
        tester.getCenter(find.byKey(const ValueKey('support_watch'))).dx,
      ),
    );
    await tap('support_skip');
    expect(calls, 0);
    await tap('settings_support');
    await tap('support_watch');
    expect(find.byKey(const ValueKey('premium_success')), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap('settings_support');
    await tap('support_watch');
    expect(calls, 2);
    await tap('premium_done');
    expect(find.byKey(const ValueKey('settings_support')), findsNothing);
    final until = (await SharedPreferences.getInstance()).getInt(
      PremiumPass.key,
    )!;
    expect(
      DateTime.fromMillisecondsSinceEpoch(until)
          .difference(DateTime.now())
          .inSeconds,
      inInclusiveRange(1740, 1800),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
