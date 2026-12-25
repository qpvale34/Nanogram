import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:integration_test/integration_test.dart';

import '../test/nanodoku_checkout_test.dart' as checkout;
import '../test/nanodoku_support_test.dart' as support;
import '../test/drag_test.dart' as drag;
import '../test/nanodoku_campaign_test.dart' as campaign;
import '../test/nanodoku_screen_test.dart' as nanodoku;
import '../test/nanodoku_learning_test.dart' as lesson;

import 'package:flutter/services.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Portrait even with landscape system rotation', (tester) async {
    await tester.pumpAndSettle();
    final size = tester.view.physicalSize;
    expect(size.height, greaterThan(size.width));
  });
  testWidgets('Android accepts menu, placement and error haptics', (
    tester,
  ) async {
    await HapticFeedback.selectionClick();
    await HapticFeedback.lightImpact();
    await HapticFeedback.heavyImpact();
  });
  testWidgets('Nanodoku can share its installed single APK', (tester) async {
    const channel = MethodChannel('com.nanodoku.app/share');
    final path = await channel.invokeMethod<String>('installedApk');
    expect(path, endsWith('.apk'));
    expect(File(path!).lengthSync(), greaterThan(0));
  });
  drag.main();
  nanodoku.main();
  campaign.main();
  lesson.main();
  checkout.main();
  support.main();

  testWidgets(
    'Android AdMob demo units load or fall back without granting a reward',
    (tester) async {
      // Real SDK, Google sample units only. Never play or click an ad in CI.
      await SampleAds.initialize();
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: SampleBanner())),
        ),
      );
      var rewardedLoaded = false;
      var credited = false;
      final result = await SampleAds.watch(
        canShow: () {
          rewardedLoaded = true;
          return false;
        },
        onEarned: () => credited = true,
      );
      for (
        var i = 0;
        i < 50 &&
            find.byType(AdWidget).evaluate().isEmpty &&
            tester.getSize(find.byType(SampleBanner)).height > 0;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump();
      final bannerLoaded = find.byType(AdWidget).evaluate().isNotEmpty;
      debugPrint(
        'AdMob demo load: banner=$bannerLoaded rewarded=$rewardedLoaded',
      );
      expect(result, RewardResult.unavailable);
      expect(credited, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
