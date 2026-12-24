import 'still_menu.dart';

import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:reklam_getirisi_uygulamasi/services/premium_pass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/confetti_overlay.dart';

void main() {
  stillMenu();
  testWidgets('Pass expires exactly 30 minutes after reward across restarts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'development_premium_v1': true});
    final pass = PremiumPass(clock: tester.binding.clock.now);
    await pass.restore();
    expect(pass.active, isFalse);
    await pass.grantReward();
    expect(pass.remaining, const Duration(minutes: 30));
    await tester.pump(const Duration(minutes: 12));
    pass.dispose();
    final restored = PremiumPass(clock: tester.binding.clock.now);
    await restored.restore();
    expect(restored.remaining, const Duration(minutes: 18));
    var notified = false;
    restored.addListener(() => notified = true);
    await tester.pump(const Duration(minutes: 17, seconds: 59));
    expect(restored.active, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(restored.active, isFalse);
    expect(notified, isTrue);
    restored.dispose();
  });

  testWidgets(
    'Only an earned reward unlocks Premium, including after restart',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      var result = RewardResult.unavailable;
      await tester.pumpWidget(Nanogram3DApp(watchAd: () async => result));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('menu_settings_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(Scaffold).last), const Size(360, 640));
      expect(find.text('Premium Avantajları'), findsOneWidget);
      expect(find.text('Reklamsız oyun'), findsOneWidget);
      expect(find.text('2–11. aşamalarda 30 ek model.'), findsOneWidget);
      expect(
        find.text('2–11. aşamalarda ilerledikçe 30 ek model açılır.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('premium_code')), findsNothing);
      expect(
        tester
            .widget<ListTile>(find.byKey(const ValueKey('premium_purchase')))
            .enabled,
        false,
      );
      final reward = find.byKey(const ValueKey('premium_reward'));
      for (final status in [RewardResult.unavailable, RewardResult.skipped]) {
        result = status;
        await tester.ensureVisible(reward);
        await tester.tap(reward);
        await tester.pumpAndSettle();
        expect(
          (await SharedPreferences.getInstance()).containsKey(PremiumPass.key),
          false,
        );
        expect(find.byType(GoldenHeart), findsNothing);
      }
      result = RewardResult.earned;
      await tester.ensureVisible(reward);
      await tester.tap(reward);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(GoldenHeart), findsOneWidget);
      expect(find.byType(ConfettiOverlay), findsOneWidget);
      expect(find.text('Teşekkürler!'), findsOneWidget);
      expect(find.byKey(const ValueKey('premium_done')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('premium_done')));
      await tester.tap(find.byKey(const ValueKey('premium_done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('premium_done')), findsNothing);
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu_settings_button')));
      await tester.pumpAndSettle();
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Scaffold).last), const Size(360, 640));
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);
      expect(find.text('Premium Avantajları'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('premium_done')));
      await tester.tap(find.byKey(const ValueKey('premium_done')));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('Verified store purchase unlocks Premium after cancellation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final fake = _FakePremiumStore();

    await tester.pumpWidget(Nanogram3DApp(store: fake));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_settings_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('menu_premium')));
    await tester.pumpAndSettle();

    final purchase = find.byKey(const ValueKey('premium_purchase'));
    expect(tester.widget<ListTile>(purchase).enabled, isTrue);

    await tester.ensureVisible(purchase);
    await tester.tap(purchase);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('premium_success')), findsNothing);
    expect(find.text('PREMIUM AKTİF'), findsNothing);

    fake.nextPurchaseResult = true;
    await tester.ensureVisible(purchase);
    await tester.tap(purchase);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('premium_success')), findsOneWidget);
    expect(find.text('Satın alma başarılı!'), findsOneWidget);
    expect(find.text('Teşekkürler!'), findsOneWidget);
    expect(find.byType(GoldenHeart), findsOneWidget);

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
