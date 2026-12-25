import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
}
