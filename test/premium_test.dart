import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/services/premium_pass.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:reklam_getirisi_uygulamasi/services/studio_shop.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Legacy ad timestamps grant nothing, only verified Play restores',
    () async {
      SharedPreferences.setMockInitialValues({PremiumPass.key: 2999999999999});
      final store = _FakePremiumStore();
      final pass = PremiumPass(store: store);
      addTearDown(pass.dispose);
      await pass.restore();
      expect(pass.active, isFalse);
      store.nextPurchaseResult = true;
      expect(await pass.purchase(), isTrue);
      final restored = PremiumPass(store: store);
      addTearDown(restored.dispose);
      await restored.restore();
      expect(restored.active, isTrue);
    },
  );
  test('Test bundle can be revoked separately from test items', () async {
    SharedPreferences.setMockInitialValues({});
    final shop = StudioShop();
    addTearDown(shop.dispose);
    expect(shop.remaining, 24);
    await shop.testBuy(Studio.badgePhoenix);
    await shop.select(Studio.badgePhoenix);
    await shop.testBuy(Studio.bundle);
    expect(shop.testPremium, isTrue);
    await shop.select(Studio.buddyCat);
    expect(shop.buddy, Studio.buddyCat);
    await shop.exitTestPremium();
    expect(shop.testPremium, isFalse);
    expect(shop.badge, Studio.badgePhoenix);
    expect(shop.buddy, Studio.buddyNone);
    await shop.clearTests();
    expect(shop.hasTests, isFalse);
    expect(shop.badge, Studio.badgeNone);
  });

  testWidgets(
    'Developer test code unlocks Premium, returns to settings, and test_premium_exit resets only test bundle',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        Nanogram3DApp(watchAd: () async => RewardResult.earned),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('menu_settings_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pumpAndSettle();

      expect(find.text('Reklamsız oyun'), findsOneWidget);
      expect(find.text('Kesintisiz ilerleme'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('premium_code')),
        '123456',
      );
      await tester.pump();
      final submit = find.byKey(const ValueKey('premium_submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.byKey(const ValueKey('premium_success')), findsOneWidget);
      expect(find.text('Teşekkürler!'), findsOneWidget);
      final done = find.byKey(const ValueKey('premium_done'));
      await tester.ensureVisible(done);
      await tester.tap(done);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('premium_done')), findsNothing);
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Scaffold).last), const Size(360, 640));
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);

      final exit = find.byKey(const ValueKey('test_premium_exit'));
      await tester.ensureVisible(exit);
      await tester.tap(exit);
      await tester.pumpAndSettle();
      expect(find.text('PREMIUM AKTİF'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Paid store purchase unlocks Premium and persists', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final fake = _FakePremiumStore();
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(Nanogram3DApp(store: fake));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('menu_settings_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_premium')));
    await tester.pumpAndSettle();

    final purchase = find.byKey(const ValueKey('premium_purchase'));
    await tester.ensureVisible(purchase);
    await tester.tap(purchase);
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(purchase).enabled, isTrue);

    fake.nextPurchaseResult = true;
    await tester.ensureVisible(purchase);
    await tester.tap(purchase);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('premium_success')), findsOneWidget);
    expect(find.text('Satın alma başarılı!'), findsOneWidget);
    expect(find.text('Teşekkürler!'), findsOneWidget);
    final done = find.byKey(const ValueKey('premium_done'));
    expect(done, findsOneWidget);
    await tester.ensureVisible(done);
    await tester.tap(done);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('premium_done')), findsNothing);
    expect(find.text('PREMIUM AKTİF'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _FakePremiumStore implements PremiumStore {
  bool purchased = false;
  bool nextPurchaseResult = false;

  @override
  Future<bool> purchaseVerified() async {
    if (!nextPurchaseResult) return false;
    purchased = true;
    return true;
  }

  @override
  Future<bool> restoreVerified() async => purchased;
}
