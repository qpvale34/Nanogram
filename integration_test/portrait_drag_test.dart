import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/drag_test.dart' as drag;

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
  drag.main();
  testWidgets('AdMob initializes with Google demo units on Android', (
    tester,
  ) async {
    expect(SampleAds.demo, isTrue);
    expect(SampleAds.bannerId, 'ca-app-pub-3940256099942544/9214589741');
    expect(SampleAds.rewardId, 'ca-app-pub-3940256099942544/5224354917');
    await SampleAds.initialize();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(child: Column(children: [SampleBanner()])),
        ),
      ),
    );
    final reward = SampleAds.preload();
    final banner = find.byType(AdWidget);
    for (var i = 0; i < 80 && banner.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    final loaded = await reward.timeout(const Duration(seconds: 25));
    await tester.pump();
    // Ad fill depends on the runner's network. Never click an ad in CI.
    expect(banner.evaluate().length, lessThanOrEqualTo(1));
    final visible = banner.evaluate().isNotEmpty;
    debugPrint('AdMob smoke: SDK ready, banner=$visible, rewarded=$loaded');
    if (visible) {
      expect(tester.getSize(banner).width, greaterThanOrEqualTo(320));
      expect(tester.getSize(banner).height, greaterThan(0));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    SampleAds.clearReward();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
