import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Unavailable ad never blocks a later support choice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      Nanogram3DApp(watchAd: () async => RewardResult.unavailable),
    );
    await tester.pump();
    Future<void> tap(String id) async {
      final item = find.byKey(ValueKey(id));
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await tap('menu_settings_button');
    await tap('settings_support');
    await tap('support_watch');
    expect(find.byKey(const ValueKey('premium_success')), findsNothing);
    expect(find.textContaining('Reklam yüklenemedi'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tap('settings_support');
    await tap('support_skip');
    expect(find.byKey(const ValueKey('support_dialog')), findsNothing);
  });
}
